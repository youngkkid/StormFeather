import Foundation

enum Wind: String, Codable, CaseIterable, Identifiable {
    case n = "N", ne = "NE", e = "E", se = "SE", s = "S", sw = "SW", w = "W", nw = "NW", calm = "Calm", unknown = "Unknown"
    var id: String { rawValue }
    static let directions: [Wind] = [.n,.ne,.e,.se,.s,.sw,.w,.nw]
    var description: String { switch self { case .n: "North"; case .ne: "Northeast"; case .e: "East"; case .se: "Southeast"; case .s: "South"; case .sw: "Southwest"; case .w: "West"; case .nw: "Northwest"; case .calm,.unknown: rawValue } }
}
enum Weather: String, CaseIterable, Codable, Identifiable {
    case clear = "Clear", cloudy = "Cloudy", rain = "Rain", fog = "Fog", snow = "Snow", unknown = "Unknown"
    var id: String { rawValue }
    var icon: String { switch self { case .clear: "sun.max"; case .cloudy: "cloud"; case .rain: "cloud.rain"; case .fog: "cloud.fog"; case .snow: "snowflake"; case .unknown: "questionmark.circle" } }
}
struct Species: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
}
struct Sighting: Codable, Identifiable, Equatable {
    var id = UUID()
    var speciesID: UUID
    var count: Int
    var time: Date
    var note = ""
}
struct Outing: Codable, Identifiable, Equatable {
    var id = UUID()
    var locality: String
    var started: Date
    var finished: Date?
    var weather: Weather = .unknown
    var wind: Wind = .unknown
    var note = ""
    var sightings: [Sighting] = []
    var total: Int { sightings.reduce(0) { $0 + $1.count } }
    var unique: Int { Set(sightings.map(\.speciesID)).count }
}
enum Badge: String, Codable, CaseIterable, Identifiable {
    case expedition = "First Expedition", mark = "Field Mark", ten = "Watchful Ten", voices = "Three Voices", closed = "Closed Circuit", winds = "Wind Collector"
    var id: String { rawValue }
    var target: Int { switch self { case .expedition,.mark: 1; case .ten: 10; case .voices,.closed,.winds: 3 } }
    var hint: String { switch self { case .expedition: "Start an outing"; case .mark: "Record a sighting"; case .ten: "Count ten birds"; case .voices: "Observe three species"; case .closed: "Finish three outings"; case .winds: "Log birds under three directional winds" } }
    var symbol: String { switch self { case .expedition: "location.north.circle"; case .mark: "eye"; case .ten: "number"; case .voices: "bird"; case .closed: "checkmark.circle"; case .winds: "wind" } }
    func count(_ book: Notebook) -> Int {
        switch self {
        case .expedition: book.outings.count
        case .mark: book.outings.reduce(0) { $0 + $1.sightings.count }
        case .ten: book.outings.reduce(0) { $0 + $1.total }
        case .voices: Set(book.outings.flatMap(\.sightings).map(\.speciesID)).count
        case .closed: book.outings.filter { $0.finished != nil }.count
        case .winds: Set(book.outings.filter { !$0.sightings.isEmpty && Wind.directions.contains($0.wind) }.map(\.wind)).count
        }
    }
}
struct Notebook: Codable, Equatable {
    var outings: [Outing] = []
    var catalog: [Species] = []
    var earned: Set<Badge> = []
    mutating func award() { let unlocked=Badge.allCases.filter { $0.count(self) >= $0.target }; earned.formUnion(unlocked) }
    var sightings: [Sighting] { outings.flatMap(\.sightings) }
    var active: Outing? { outings.first { $0.finished == nil } }
    func name(_ id: UUID) -> String { catalog.first { $0.id == id }?.name ?? "Unavailable species" }
}
struct SpeciesCount: Identifiable, Equatable {
    var id: UUID
    var name: String
    var count: Int
}
struct CompassSummary: Equatable {
    let values: [Wind:Int]
    let species: [SpeciesCount]
    let outingCount: Int
    var total: Int { values.values.reduce(0,+) }
    var maxDirection: Int { Wind.directions.map { values[$0, default: 0] }.max() ?? 0 }
    func fraction(_ direction: Wind) -> Double { maxDirection > 0 && Wind.directions.contains(direction) ? Double(values[direction, default: 0])/Double(maxDirection) : 0 }
}
enum FieldRules {
    static let ens = Locale(identifier: "en_US")
    static let outingLimit = 300, speciesLimit = 500, sightingLimit = 2000
    static func trimmed(_ value: String) -> String { value.trimmingCharacters(in: .whitespacesAndNewlines) }
    static func speciesName(_ value: String) -> String { value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ") }
    static func normal(_ value: String) -> String { speciesName(value).lowercased(with: ens) }
    static func day(_ date: Date) -> String { date.formatted(.dateTime.month(.abbreviated).day().year().locale(ens)) }
    static func time(_ date: Date, military: Bool) -> String {
        let formatter = DateFormatter(); formatter.locale = ens; formatter.dateFormat = military ? "HH:mm" : "h:mm a"; return formatter.string(from: date)
    }
    static func speciesError(_ value: Species, catalog: [Species]) -> String? {
        let title = speciesName(value.name)
        if title.isEmpty || title.count > 70 { return "Enter a species name (1–70 characters)." }
        if catalog.contains(where: { $0.id != value.id && normal($0.name) == normal(title) }) { return "This species is already in your checklist." }
        return nil
    }
    static func outingError(_ outing: Outing, now: Date = .now) -> String? {
        if trimmed(outing.locality).isEmpty || trimmed(outing.locality).count > 80 { return "Enter a locality (1–80 characters)." }
        if outing.note.count > 1000 { return "Outing notes must be 1,000 characters or fewer." }
        if outing.started > now { return "The start cannot be in the future." }
        if let finish = outing.finished, finish < outing.started || finish > now { return "The finish must be between the start and now." }
        for item in outing.sightings {
            if let error = sightingError(item, outing: outing, now: now) { return error }
        }
        return nil
    }
    static func sightingError(_ sighting: Sighting, outing: Outing, now: Date = .now) -> String? {
        if !(1...999).contains(sighting.count) { return "Enter a count from 1 to 999." }
        if sighting.note.count > 500 { return "Sighting notes must be 500 characters or fewer." }
        if sighting.time < outing.started || sighting.time > (outing.finished ?? now) { return "Choose a sighting time within this outing." }
        return nil
    }
    static func integrity(_ book: Notebook) -> String? {
        if book.outings.count > outingLimit || book.catalog.count > speciesLimit || book.sightings.count > sightingLimit { return "Notebook capacity reached." }
        if book.outings.filter({ $0.finished == nil }).count > 1 { return "Only one outing may be open." }
        if Set(book.outings.map(\.id)).count != book.outings.count || Set(book.catalog.map(\.id)).count != book.catalog.count || Set(book.sightings.map(\.id)).count != book.sightings.count { return "Duplicate identifiers in notebook." }
        for species in book.catalog { if let error = speciesError(species, catalog: book.catalog) { return error } }
        let speciesIDs = Set(book.catalog.map(\.id))
        for outing in book.outings {
            if let error = outingError(outing) { return error }
            if outing.sightings.contains(where: { !speciesIDs.contains($0.speciesID) }) { return "Some sightings reference unavailable species." }
        }
        return nil
    }
    static func summary(_ book: Notebook, outingID: UUID? = nil) -> CompassSummary {
        let outings = book.outings.filter { outingID == nil || $0.id == outingID }
        var wind: [Wind:Int] = [:], counts: [UUID:Int] = [:]
        for outing in outings {
            wind[outing.wind, default: 0] += outing.total
            for s in outing.sightings { counts[s.speciesID, default: 0] += s.count }
        }
        let sorted = counts.map { SpeciesCount(id: $0.key, name: book.name($0.key), count: $0.value) }.sorted { $0.count == $1.count ? normal($0.name) < normal($1.name) : $0.count > $1.count }
        return CompassSummary(values: wind, species: sorted, outingCount: outings.count)
    }
}
