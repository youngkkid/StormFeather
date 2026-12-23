import XCTest

final class StormFeatherUITests:XCTestCase {
    override func setUpWithError()throws{continueAfterFailure=false}
    #if DEBUG
    func testFieldTallyAndRelaunch()throws{
        let app=XCUIApplication();app.launchArguments=["-sf-ui-test","-sf-ui-reset","-sf-reset-welcome"];app.launch()
        XCTAssertTrue(app.buttons["welcomeNext"].waitForExistence(timeout:12))
        app.buttons["welcomeNext"].tap();app.buttons["welcomeFinish"].tap()
        XCTAssertTrue(app.buttons["startOuting"].waitForExistence(timeout:6));app.buttons["startOuting"].tap()
        XCTAssertTrue(app.textFields["localityField"].waitForExistence(timeout:5));app.buttons["saveOuting"].tap()
        XCTAssertTrue(app.alerts["Check your outing"].waitForExistence(timeout:3));app.alerts.buttons["OK"].tap()
        app.textFields["localityField"].tap();app.textFields["localityField"].typeText("Harbor Watch")
        XCTAssertTrue(app.buttons["saveOuting"].isHittable);app.buttons["saveOuting"].tap()
        XCTAssertTrue(app.buttons["quickTally"].waitForExistence(timeout:6));app.buttons["quickTally"].tap()
        let name=app.textFields["speciesField"];XCTAssertTrue(name.waitForExistence(timeout:5));name.tap();name.typeText("House Sparrow")
        XCTAssertTrue(app.buttons["increaseCount"].isHittable)
        app.buttons["increaseCount"].tap()
        XCTAssertEqual(app.textFields["countField"].value as? String,"2")
        XCTAssertTrue(app.buttons["saveSighting"].isHittable);app.buttons["saveSighting"].tap()
        XCTAssertTrue(app.buttons["quickTally"].waitForExistence(timeout:5))
        app.terminate();app.launchArguments=["-sf-ui-test"];app.launch()
        XCTAssertTrue(app.buttons["activeDetail"].waitForExistence(timeout:10));app.buttons["activeDetail"].tap()
        XCTAssertTrue(app.staticTexts["Harbor Watch"].waitForExistence(timeout:5))
        if !app.staticTexts["House Sparrow"].isHittable{app.swipeUp()}
        XCTAssertTrue(app.staticTexts["House Sparrow"].waitForExistence(timeout:4))
        XCTAssertTrue(app.staticTexts["×2"].exists)
        app.tabBars.buttons["Compass"].tap();XCTAssertTrue(app.staticTexts["Wind compass"].waitForExistence(timeout:5));app.swipeUp()
        XCTAssertTrue(app.staticTexts["House Sparrow"].waitForExistence(timeout:4))
        app.tabBars.buttons["Kit"].tap();XCTAssertTrue(app.switches["militaryTime"].waitForExistence(timeout:5))
        app.buttons["kitChecklist"].tap()
        XCTAssertTrue(app.buttons["addSpecies"].waitForExistence(timeout:5));app.buttons["addSpecies"].tap()
        let catalogName=app.textFields["catalogSpeciesName"]
        XCTAssertTrue(catalogName.waitForExistence(timeout:5));catalogName.tap();catalogName.typeText("Unsaved QA species")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Keep editing"].waitForExistence(timeout:4));app.buttons["Keep editing"].tap()
        XCTAssertEqual(catalogName.value as? String,"Unsaved QA species")
        app.buttons["Cancel"].tap();XCTAssertTrue(app.buttons["Discard"].waitForExistence(timeout:4));app.buttons["Discard"].tap()
        XCTAssertTrue(app.buttons["addSpecies"].waitForExistence(timeout:5))
        XCTAssertFalse(app.staticTexts["Unsaved QA species"].exists)
        app.navigationBars["Checklist"].buttons.firstMatch.tap()
        app.buttons["achievementsLink"].tap();XCTAssertTrue(app.staticTexts.containing(NSPredicate(format:"label CONTAINS %@", "First Expedition")).firstMatch.waitForExistence(timeout:5))
    }
    #else
    func testReleaseClean()throws{
        let app=XCUIApplication();app.launch()
        XCTAssertTrue(app.buttons["welcomeNext"].waitForExistence(timeout:12))
        app.buttons["welcomeNext"].tap()
        XCTAssertFalse(app.buttons["Explore sample outings"].exists)
        app.buttons["welcomeFinish"].tap()
        XCTAssertTrue(app.buttons["startOuting"].waitForExistence(timeout:6))
        XCTAssertTrue(app.staticTexts["The horizon is open"].exists)
    }
    #endif
}
