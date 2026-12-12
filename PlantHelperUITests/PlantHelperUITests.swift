import UIKit
import XCTest

final class PlantHelperUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor
    func testPasswordFieldKeepsTypedAndPastedSpecialCharacters() {
        let app = XCUIApplication()
        app.launchArguments = ["-planthelper-signed-out-fixture"]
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
        if (password.value as? String)?.count == typedSample.count {
            password.press(forDuration: 1.0)
            let paste = app.descendants(matching: .any).matching(
                NSPredicate(format: "label == %@ OR label == %@", "Paste", "Вставить")
            ).firstMatch
            XCTAssertTrue(paste.waitForExistence(timeout: 3))
            paste.tap()
        }
        XCTAssertEqual((password.value as? String)?.count, typedSample.count + pastedSample.count)
    }

    @MainActor
    func testAuthenticationScreen() {
        let app = launch("-planthelper-signed-out-fixture")
        XCTAssertTrue(app.secureTextFields["Пароль"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        capture("01-auth", app)
    }

    @MainActor
    func testMainScreensAndLogout() {
        let app = launch("-planthelper-fixtures")
        XCTAssertTrue(app.staticTexts["Монстера"].firstMatch.waitForExistence(timeout: 8))
        capture("02-home", app)

        app.tabBars.buttons["Растения"].tap()
        let monstera = app.staticTexts["Монстера"].firstMatch
        XCTAssertTrue(monstera.waitForExistence(timeout: 5))
        capture("03-plants", app)
        monstera.tap()
        XCTAssertTrue(app.buttons["Изменить"].waitForExistence(timeout: 5))
        capture("04-plant-detail", app)

        app.tabBars.buttons["Календарь"].tap()
        XCTAssertTrue(app.navigationBars["Календарь ухода"].waitForExistence(timeout: 5))
        capture("05-calendar", app)

        app.tabBars.buttons["AI Помощник"].tap()
        XCTAssertTrue(app.staticTexts["Общие советы по растениям"].waitForExistence(timeout: 5))
        let question = app.descendants(matching: .any)["aiQuestion"].firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5))
        question.tap()
        question.typeText("How often should I water my plants?")
        app.buttons["Получить совет"].firstMatch.tap()
        let advice = app.staticTexts["Перед поливом проверьте, подсох ли верхний слой грунта."]
        XCTAssertTrue(advice.waitForExistence(timeout: 5))
        app.swipeUp()
        capture("06-ai", app)

        app.tabBars.buttons["Настройки"].tap()
        let logout = app.buttons["Выйти"]
        if !logout.isHittable { app.swipeUp() }
        XCTAssertTrue(logout.waitForExistence(timeout: 5))
        logout.tap()
        let confirm = app.alerts.buttons["Выйти"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.secureTextFields["Пароль"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.firstMatch.exists)
    }

    @MainActor
    private func launch(_ argument: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [argument, "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
        return app
    }

    @MainActor
    private func capture(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
