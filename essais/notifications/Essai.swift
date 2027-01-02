import XCTest

/// Sur un iPhone simulé, avec le site en ligne : la question, l'accord, une notification touchée application en arrière-plan, puis application fermée.
final class Essai: XCTestCase {
    let app = XCUIApplication(), accueil = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    override func setUp() { continueAfterFailure = false }
    func photo(_ nom: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = nom; a.lifetime = .keepAlways; add(a) }
    func bouton(_ nom: String, _ attente: TimeInterval = 60) -> XCUIElement {
        let b = app.webViews.buttons[nom].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: attente), "bouton absent : " + nom)
        for _ in 0..<8 where !b.isHittable { app.swipeUp(velocity: .slow) }
        return b
    }
    func toucherNotification() {
        let n = accueil.otherElements.matching(NSPredicate(format: "identifier == 'NotificationShortLookView' OR label CONTAINS 'Essai sur iPhone'")).firstMatch
        XCTAssertTrue(n.waitForExistence(timeout: 120), "notification absente"); photo("notification"); n.tap()
    }
    func testNotification() {
        app.launch()
        bouton("Non merci", 150).tap(); photo("question")
        bouton("Me prévenir").tap()
        let alerte = accueil.alerts.firstMatch
        XCTAssertTrue(alerte.waitForExistence(timeout: 40), "iPhone ne demande pas l'autorisation"); photo("autorisation")
        for nom in ["Allow", "Autoriser"] where alerte.buttons[nom].exists { alerte.buttons[nom].tap(); break }
        let fait = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'C’est fait'")).firstMatch
        let ok = fait.waitForExistence(timeout: 60); photo("accepte"); XCTAssertTrue(ok, "le site n'a pas reçu l'accord")
        XCUIDevice.shared.press(.home); toucherNotification()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        let titre = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Le groupe d’abord, puis votre société'")).firstMatch
        XCTAssertTrue(titre.waitForExistence(timeout: 60), "page Actualités non ouverte"); photo("page en arriere-plan")
        app.terminate(); toucherNotification()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 40))
        XCTAssertTrue(titre.waitForExistence(timeout: 90), "page Actualités non ouverte au démarrage"); photo("page au demarrage")
        bouton("Ne plus me prévenir").tap(); sleep(6); photo("arrete")
        XCTAssertTrue(app.webViews.buttons["Me prévenir"].firstMatch.waitForExistence(timeout: 20), "l'arrêt n'a pas marché")
    }
}
