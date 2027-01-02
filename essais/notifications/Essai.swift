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
    /// La bannière passe vite : on la cherche, puis on ouvre le centre de notifications si elle n'est pas attrapée
    func toucherNotification() {
        let motif = NSPredicate(format: "label CONTAINS[c] 'Essai sur iPhone' OR identifier == 'NotificationShortLookView' OR identifier == 'NotificationCell'")
        let n = accueil.descendants(matching: .any).matching(motif).firstMatch
        for _ in 0..<15 where app.state == .runningForeground { sleep(1) }
        // Une notification part toutes les douze secondes et la bannière passe vite : on la touche dès qu'elle est là, et on recommence si elle a filé
        for _ in 0..<12 where app.state != .runningForeground {
            guard n.waitForExistence(timeout: 30) else { continue }
            let f = n.frame; guard f.width > 50 else { continue }
            accueil.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap(); sleep(4)
        }
        XCTAssertEqual(app.state, .runningForeground, "notification absente ou non touchée")
    }
    func testNotification() {
        app.launch()
        bouton("Non merci", 150).tap(); photo("question")
        bouton("Me prévenir").tap()
        let alerte = accueil.alerts.firstMatch
        XCTAssertTrue(alerte.waitForExistence(timeout: 40), "iPhone ne demande pas l'autorisation"); photo("autorisation")
        for nom in ["Allow", "Autoriser"] where alerte.buttons[nom].exists { alerte.buttons[nom].tap(); break }
        let fait = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'C’est fait'")).firstMatch
        // Un téléphone simulé n'obtient pas toujours d'adresse d'Apple : on le note, et la suite reste à vérifier
        let ok = fait.waitForExistence(timeout: 45); photo("accepte"); print("ADRESSE APPLE", ok ? "reçue" : "absente sur ce téléphone simulé")
        for t in app.webViews.staticTexts.allElementsBoundByIndex.prefix(40) where t.label.count > 20 { print("LU", t.label.prefix(120)) }
        XCUIDevice.shared.press(.home); toucherNotification()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
        let titre = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'vous irez à « Actualités »' OR label CONTAINS 'vous irez à' OR label CONTAINS 'Le groupe d’abord, puis votre société'")).firstMatch
        // Sans société choisie, le site demande d'abord la société, et annonce « Ensuite, vous irez à « Actualités » »
        let une = titre.waitForExistence(timeout: 60); photo("page en arriere-plan")
        if !une { for t in app.webViews.staticTexts.allElementsBoundByIndex.prefix(30) { print("VU", t.label.prefix(120)) } }
        XCTAssertTrue(une, "page Actualités non ouverte"); print("ADRESSE APPLE : page ouverte, application en arrière-plan")
        app.terminate(); toucherNotification()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 40))
        XCTAssertTrue(titre.waitForExistence(timeout: 90), "page Actualités non ouverte au démarrage"); photo("page au demarrage"); print("ADRESSE APPLE : page ouverte, application fermée")
        guard ok else { return }
        bouton("Ne plus me prévenir").tap(); sleep(6); photo("arrete")
        XCTAssertTrue(app.webViews.buttons["Me prévenir"].firstMatch.waitForExistence(timeout: 20), "l'arrêt n'a pas marché")
    }
}
