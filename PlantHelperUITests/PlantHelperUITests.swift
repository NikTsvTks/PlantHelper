//
//  PlantHelperUITests.swift
//  PlantHelperUITests
//
//  Created by Никита Цветков on 12/10/2025.
//

import UIKit
import XCTest

final class PlantHelperUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()

        // Use XCTAssert and related functions to verify your tests produce the correct results.
    }

    @MainActor
    func testPasswordFieldKeepsTypedAndPastedSpecialCharacters() {
        let app = XCUIApplication()
        app.launchArguments += ["-auth_token", ""]
        app.launch()

        let password = app.secureTextFields["Пароль"]
        XCTAssertTrue(password.waitForExistence(timeout: 5))
        password.tap()

        let typedSample = "A!#$%&*"
        password.typeText(typedSample)
        XCTAssertEqual((password.value as? String)?.count, typedSample.count)

        let pastedSample = "тест+/?="
        UIPasteboard.general.string = pastedSample
        password.typeKey("v", modifierFlags: .command)
        XCTAssertEqual((password.value as? String)?.count, typedSample.count + pastedSample.count)
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
