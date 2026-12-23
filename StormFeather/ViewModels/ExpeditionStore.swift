import Foundation
import Observation

protocol NotebookFile {
    func read() throws -> Notebook
    func write(_ book: Notebook) throws
}
enum StorageFault: LocalizedError {
    case corrupt(Bool), invalid(String)
    var errorDescription: String? {
        switch self {
        case .corrupt(let archived): archived ? "The notebook could not be read. A recovery copy was saved and the original was preserved. Editing is disabled." : "The notebook could not be read. The original was preserved. Editing is disabled; a recovery copy could not be created."
        case .invalid(let reason): reason
        }
    }
}
struct DiskNotebook: NotebookFile {
    let url: URL
    static var production: Self { Self(url: URL.applicationSupportDirectory.appending(path: "StormFeather/notebook.json")) }
    func read() throws -> Notebook {
        do {
            let data: Data
            do { data = try Data(contentsOf: url) }
            catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoSuchFileError {
                return Notebook()
            }
            let book = try JSONDecoder().decode(Notebook.self, from: data)
            if let error = FieldRules.integrity(book) { throw StorageFault.invalid(error) }
            return book
        } catch {
            let timestamp = Int(Date.now.timeIntervalSince1970)
            let copy = url.deletingLastPathComponent().appending(path: "notebook-\(timestamp)-\(UUID().uuidString).corrupt")
            let archived: Bool
            do { try FileManager.default.copyItem(at: url, to: copy); archived = true } catch { archived = false }
            throw StorageFault.corrupt(archived)
        }
    }
    func write(_ book: Notebook) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(book).write(to: url, options: [.atomic])
    }
}
struct PreviewNotebook: NotebookFile {
    let book: Notebook
    func read() throws -> Notebook { book }
    func write(_ book: Notebook) throws {}
}
@MainActor @Observable
final class StormStore {
    private(set) var notebook = Notebook()
    private(set) var blocked = false
    var storageMessage: String?
    var lastEarned: Badge?
    @ObservationIgnored private let file: NotebookFile
    init(file: NotebookFile = DiskNotebook.production) {
        self.file = file
        do { notebook = try file.read() }
        catch { blocked = true; storageMessage = error.localizedDescription }
    }
    var outings: [Outing] { notebook.outings.sorted { $0.started > $1.started } }
    var catalog: [Species] { notebook.catalog.sorted { FieldRules.normal($0.name) < FieldRules.normal($1.name) } }
    var active: Outing? { notebook.active }
    func outing(_ id: UUID) -> Outing? { notebook.outings.first { $0.id == id } }
    func species(_ id: UUID) -> Species? { notebook.catalog.first { $0.id == id } }
    func perform(_ change: (inout Notebook) throws -> Void) -> String? {
        guard !blocked else { return "Editing is disabled because the notebook could not be read." }
        var candidate = notebook
        do {
            try change(&candidate)
            if let problem = FieldRules.integrity(candidate) { return problem }
            candidate.award()
            let new = candidate.earned.subtracting(notebook.earned)
            try file.write(candidate)
            notebook = candidate
            lastEarned = Badge.allCases.first { new.contains($0) }
            return nil
        } catch let fault as StorageFault {
            return fault.errorDescription ?? "The notebook could not be saved. Your previous records are unchanged."
        } catch {
            return "The notebook could not be saved. Your previous records are unchanged."
        }
    }
    func saveOuting(_ draft: Outing) -> String? {
        var edited = draft; edited.locality = FieldRules.trimmed(edited.locality)
        return perform { book in
            if let idx = book.outings.firstIndex(where: { $0.id == edited.id }) {
                // Preserve latest entries; editor changes only outing fields.
                edited.sightings = book.outings[idx].sightings
                edited.finished = book.outings[idx].finished
                book.outings[idx] = edited
            } else { book.outings.append(edited) }
        }
    }
    func finish(_ id: UUID, at time: Date = .now) -> String? {
        perform { book in
            guard let idx = book.outings.firstIndex(where: { $0.id == id }), book.outings[idx].finished == nil else { throw StorageFault.invalid("This outing is already closed or unavailable.") }
            book.outings[idx].finished = time
        }
    }
    func deleteOuting(_ id: UUID) -> String? { perform { $0.outings.removeAll { $0.id == id } } }
    func saveSpecies(_ species: Species) -> String? {
        var value = species; value.name = FieldRules.speciesName(value.name)
        return perform { book in
            if let idx = book.catalog.firstIndex(where: { $0.id == value.id }) { book.catalog[idx] = value }
            else { book.catalog.append(value) }
        }
    }
    func deleteSpecies(_ id: UUID) -> String? {
        perform { book in
            guard !book.sightings.contains(where: { $0.speciesID == id }) else { throw StorageFault.invalid("This species is linked to recorded sightings. Remove those sightings before deleting it.") }
            book.catalog.removeAll { $0.id == id }
        }
    }
    func saveSighting(_ sighting: Sighting, speciesName: String, outingID: UUID) -> String? {
        perform { book in
            guard let i = book.outings.firstIndex(where: { $0.id == outingID }) else { throw StorageFault.invalid("Outing no longer exists.") }
            let normalized = FieldRules.speciesName(speciesName)
            var row = sighting
            if let known = book.catalog.first(where: { FieldRules.normal($0.name) == FieldRules.normal(normalized) }) { row.speciesID = known.id }
            else {
                let new = Species(name: normalized)
                if let issue = FieldRules.speciesError(new, catalog: book.catalog) { throw StorageFault.invalid(issue) }
                book.catalog.append(new); row.speciesID = new.id
            }
            row.note = FieldRules.trimmed(row.note)
            if let j = book.outings[i].sightings.firstIndex(where: { $0.id == row.id }) { book.outings[i].sightings[j] = row }
            else { book.outings[i].sightings.append(row) }
        }
    }
    func deleteSighting(_ sighting: UUID, outingID: UUID) -> String? {
        perform { book in
            guard let i = book.outings.firstIndex(where: { $0.id == outingID }) else { throw StorageFault.invalid("Outing no longer exists.") }
            book.outings[i].sightings.removeAll { $0.id == sighting }
        }
    }
    #if DEBUG
    func loadExamples() -> String? {
        guard notebook.outings.isEmpty, notebook.catalog.isEmpty else { return "The notebook already contains records." }
        return perform { $0 = Self.example }
    }
    static var example: Notebook {
        let gull = Species(name: "Herring Gull"), sparrow = Species(name: "House Sparrow")
        let start = Date.now.addingTimeInterval(-172800)
        let outing = Outing(locality: "Harbor bluff", started: start, finished: start.addingTimeInterval(3600), weather: .cloudy, wind: .ne, note: "Morning walk.", sightings: [.init(speciesID: gull.id, count: 3, time: start.addingTimeInterval(600)), .init(speciesID: sparrow.id, count: 4, time: start.addingTimeInterval(1500))])
        var book = Notebook(outings: [outing], catalog: [gull,sparrow]); book.award(); return book
    }
    #endif
}
