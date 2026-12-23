import XCTest
@testable import StormFeather

final class StormRulesTests:XCTestCase {
    func testWindSummaryAndFilter(){
        let a=Species(name:"Sparrow"),b=Species(name:"Gull"),start=Date.now.addingTimeInterval(-3000)
        let northEast=Outing(locality:"Estuary",started:start,finished:start.addingTimeInterval(400),weather:.cloudy,wind:.ne,sightings:[.init(speciesID:a.id,count:3,time:start),.init(speciesID:b.id,count:2,time:start)])
        let south=Outing(locality:"Bluff",started:start,finished:start.addingTimeInterval(450),wind:.s,sightings:[.init(speciesID:b.id,count:5,time:start)])
        let calm=Outing(locality:"Reeds",started:start,wind:.calm,sightings:[.init(speciesID:a.id,count:4,time:start)])
        let book=Notebook(outings:[northEast,south,calm],catalog:[a,b])
        let summary=FieldRules.summary(book)
        XCTAssertEqual(summary.total,14);XCTAssertEqual(summary.values[.ne],5);XCTAssertEqual(summary.values[.s],5);XCTAssertEqual(summary.values[.calm],4)
        XCTAssertEqual(summary.species.count,2);XCTAssertEqual(summary.fraction(.ne),1);XCTAssertEqual(summary.fraction(.n),0)
        let selected=FieldRules.summary(book,outingID:northEast.id);XCTAssertEqual(selected.total,5);XCTAssertEqual(selected.species.count,2)
        XCTAssertEqual(FieldRules.summary(Notebook()).fraction(.ne),0)
    }
    func testRulesRejectDuplicateAndInvalidData(){
        let bird=Species(name:"Herring Gull"),duplicate=Species(name:" herring   gull ")
        XCTAssertNotNil(FieldRules.speciesError(duplicate,catalog:[bird]))
        var outing=Outing(locality:" ",started:.now)
        XCTAssertNotNil(FieldRules.outingError(outing));outing.locality="Pier"
        let invalid=Sighting(speciesID:bird.id,count:1000,time:.now)
        XCTAssertNotNil(FieldRules.sightingError(invalid,outing:outing))
        XCTAssertNotNil(FieldRules.sightingError(Sighting(speciesID:bird.id,count:1,time:outing.started.addingTimeInterval(-1)),outing:outing))
        XCTAssertNotNil(FieldRules.integrity(Notebook(outings:[outing,Outing(locality:"Elsewhere",started:.now)],catalog:[])))
        outing.sightings=[Sighting(speciesID:bird.id,count:1,time:outing.started)]
        XCTAssertNotNil(FieldRules.integrity(Notebook(outings:[outing],catalog:[])))
    }
    @MainActor func testPersistenceEditsDeletionAndAwards() throws {
        let folder=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
        defer{try? FileManager.default.removeItem(at:folder)}
        let repo=DiskNotebook(url:folder.appending(path:"notebook.json"))
        let store=StormStore(file:repo)
        var outing=Outing(locality:"Harbor",started:Date.now.addingTimeInterval(-1000),wind:.ne)
        XCTAssertNil(store.saveOuting(outing));XCTAssertNotNil(store.saveOuting(Outing(locality:"Forest",started:.now)))
        let row=Sighting(speciesID:UUID(),count:10,time:Date.now.addingTimeInterval(-20))
        XCTAssertNil(store.saveSighting(row,speciesName:"Herring Gull",outingID:outing.id))
        let resumed=StormStore(file:repo)
        XCTAssertEqual(resumed.outing(outing.id)?.total,10)
        XCTAssertTrue(resumed.notebook.earned.contains(.ten))
        var species=resumed.catalog[0];species.name="Gull"
        XCTAssertNil(resumed.saveSpecies(species));XCTAssertEqual(resumed.notebook.name(species.id),"Gull")
        XCTAssertNotNil(resumed.deleteSpecies(species.id))
        var updated=resumed.outing(outing.id)!.sightings[0];updated.count=2
        XCTAssertNil(resumed.saveSighting(updated,speciesName:"Gull",outingID:outing.id))
        outing.locality="Pier";XCTAssertNil(resumed.saveOuting(outing));XCTAssertEqual(resumed.outing(outing.id)?.total,2)
        XCTAssertNil(resumed.finish(outing.id));XCTAssertNil(resumed.deleteSighting(updated.id,outingID:outing.id))
        XCTAssertNil(resumed.deleteSpecies(species.id));XCTAssertNil(resumed.deleteOuting(outing.id))
        let final=StormStore(file:repo);XCTAssertTrue(final.outings.isEmpty);XCTAssertTrue(final.catalog.isEmpty);XCTAssertTrue(final.notebook.earned.contains(.ten))
    }
    @MainActor func testCorruptArchiveAndReadOnly() throws {
        let folder=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        defer{try? FileManager.default.removeItem(at:folder)}
        let url=folder.appending(path:"notebook.json"),bad=Data("invalid-json".utf8)
        try bad.write(to:url)
        let store=StormStore(file:DiskNotebook(url:url))
        XCTAssertTrue(store.blocked);XCTAssertNotNil(store.saveOuting(Outing(locality:"Pier",started:.now)))
        XCTAssertEqual(try Data(contentsOf:url),bad)
        let archived=try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil).filter{$0.pathExtension=="corrupt"}
        XCTAssertEqual(archived.count,1);XCTAssertEqual(try Data(contentsOf:archived[0]),bad)
    }
    @MainActor func testFailedWriteKeepsPreviousSnapshotAndEnglishError() {
        let store=StormStore(file:FailingNotebook())
        XCTAssertFalse(store.blocked)
        let error=store.saveOuting(Outing(locality:"Pier",started:.now))
        XCTAssertEqual(error,"The notebook could not be saved. Your previous records are unchanged.")
        XCTAssertTrue(store.notebook.outings.isEmpty)
        XCTAssertTrue(store.notebook.earned.isEmpty)
    }

}

private struct FailingNotebook:NotebookFile {
    func read() throws -> Notebook {Notebook()}
    func write(_ book:Notebook) throws {
        throw NSError(domain:NSCocoaErrorDomain,code:NSFileWriteOutOfSpaceError,userInfo:[NSLocalizedDescriptionKey:"Private storage path or localized system error"])
    }
}

// Privacy settings use a single fixed document and explicit known HTTPS links.
extension StormRulesTests {
    func testPrivacyPolicyRoutingAndBundle() throws {
        XCTAssertTrue(PrivacyPolicyDocument.permitsOnline(PrivacyPolicyDocument.online))
        XCTAssertFalse(PrivacyPolicyDocument.permitsOnline(URL(string:PrivacyPolicyDocument.online.absoluteString+"?tracking=1")))
        XCTAssertFalse(PrivacyPolicyDocument.permitsOnline(URL(string:"https://example.com/")))
        XCTAssertFalse(PrivacyPolicyDocument.permitsOnline(URL(string:PrivacyPolicyDocument.online.absoluteString.replacingOccurrences(of:"https:",with:"http:"))))
        XCTAssertTrue(PrivacyPolicyDocument.permitsExplicitExternalLink(URL(string:"https://github.com/youngkkid/ios-app-privacy-policies/issues")!))
        XCTAssertFalse(PrivacyPolicyDocument.permitsExplicitExternalLink(URL(string:"https://example.com/")!))
        let file=try XCTUnwrap(PrivacyPolicyDocument.bundled)
        let html=try String(contentsOf:file,encoding:.utf8)
        XCTAssertTrue(html.contains("Storm Feather — Privacy Policy"))
    }
}
