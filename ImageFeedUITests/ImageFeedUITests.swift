import XCTest

@MainActor
final class ImageFeedUITests: XCTestCase {
    private let app = XCUIApplication()

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch(signedIn: Bool) throws {
#if DEBUG && targetEnvironment(simulator)
        continueAfterFailure = false
        let stub = try UnsplashStub()
        addTeardownBlock { stub.stop() }
        app.launchEnvironment["IMAGEFEED_TEST_PORT"] = String(try stub.start())
        if signedIn { app.launchArguments.append("-signedIn") }
        app.launch()
#else
        throw XCTSkip("Для изолированной тестовой сессии нужен Debug на симуляторе iPhone.")
#endif
    }

    private func waitForFeed() -> XCUIElement {
        let table = app.tables["feed.table"]
        XCTAssertTrue(table.cells.firstMatch.waitForExistence(timeout: 15))
        return table
    }

    func testAuth() throws {
        try launch(signedIn: false)
        let login = app.buttons["auth.login"]
        XCTAssertTrue(login.wait(for: \.isHittable, toEqual: true, timeout: 15))
        capture("Login")
        login.tap()

        let web = app.webViews["auth.webView"]
        // На холодном старте симулятор иногда пропускает первое касание.
        if !web.waitForExistence(timeout: 5), login.isHittable, !app.alerts.firstMatch.exists {
            login.tap()
        }
        let email = web.textFields.firstMatch
        XCTAssertTrue(email.wait(for: \.isHittable, toEqual: true, timeout: 40))
        email.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 15))
        let tutorial = app.buttons["Continue"]
        if tutorial.exists { tutorial.tap() }
        email.typeText("reader@example.test")
        let password = web.secureTextFields.firstMatch
        password.tap()
        let focus = NSPredicate(format: "hasKeyboardFocus == true")
        wait(for: [XCTNSPredicateExpectation(predicate: focus, object: password)], timeout: 10)
        for digit in "1234" {
            app.keys[String(digit)].tap()
        }
        let submit = web.buttons["Login"]
        XCTAssertTrue(submit.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        submit.tap()

        _ = waitForFeed()
    }

    func testFeed() throws {
        try launch(signedIn: true)
        let table = waitForFeed()
        let first = table.cells.firstMatch
        let initialID = first.identifier
        XCTAssertTrue(table.buttons["feed.like"].firstMatch.waitForExistence(timeout: 10))
        capture("Feed")
        table.swipeUp(velocity: .slow)
        XCTAssertTrue(table.buttons["feed.like"].firstMatch.waitForExistence(timeout: 10))

        let top = try XCTUnwrap(table.cells.allElementsBoundByIndex.first {
            $0.buttons["feed.like"].exists && $0.buttons["feed.like"].isHittable
        })
        XCTAssertNotEqual(top.identifier, initialID)
        let cell = table.cells[top.identifier]
        let like = cell.buttons["feed.like"]
        XCTAssertFalse(like.isSelected)
        like.tap()
        XCTAssertTrue(like.wait(for: \.isSelected, toEqual: true, timeout: 10))
        like.tap()
        XCTAssertTrue(like.wait(for: \.isSelected, toEqual: false, timeout: 10))

        cell.tap()
        let scroll = app.scrollViews["photo.scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["photo.share"].wait(for: \.isEnabled, toEqual: true, timeout: 10))
        let initial = try zoom(of: scroll)
        capture("Photo")
        scroll.pinch(withScale: 2.5, velocity: 2)
        capture("Zoomed")
        waitForZoomChange(from: initial, on: scroll)
        let enlarged = try zoom(of: scroll)
        XCTAssertGreaterThan(enlarged, initial)
        scroll.pinch(withScale: 0.5, velocity: -1)
        waitForZoomChange(from: enlarged, on: scroll)
        XCTAssertLessThan(try zoom(of: scroll), enlarged)

        app.buttons["photo.back"].tap()
        XCTAssertTrue(cell.waitForExistence(timeout: 10))
        XCTAssertFalse(like.isSelected)
    }

    func testProfile() throws {
        try launch(signedIn: true)
        _ = waitForFeed()
        app.tabBars.buttons["Профиль"].tap()

        let name = app.staticTexts["profile.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        XCTAssertEqual(name.label, "Анна Орлова")
        XCTAssertEqual(app.staticTexts["profile.login"].label, "@reader")
        XCTAssertEqual(app.staticTexts["profile.bio"].label, "Снимаю на плёнку")
        capture("Profile")

        app.buttons["profile.logout"].tap()
        app.alerts.buttons["Да"].tap()
        XCTAssertTrue(app.buttons["auth.login"].waitForExistence(timeout: 10))
    }

    private func waitForZoomChange(from value: Int, on scroll: XCUIElement) {
        let changed = NSPredicate(format: "value != %@", "\(value)%")
        let expectation = XCTNSPredicateExpectation(predicate: changed, object: scroll)
        wait(for: [expectation], timeout: 5)
    }

    private func zoom(of scroll: XCUIElement) throws -> Int {
        let value = try XCTUnwrap(scroll.value as? String)
        return try XCTUnwrap(Int(value.dropLast()))
    }
}
