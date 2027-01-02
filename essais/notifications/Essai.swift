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
    /// Touche la bannière jusqu'à voir la page attendue. L'état annoncé de l'application n'est pas fiable ici : seul compte ce qui est à l'écran.
    func toucherNotification() -> Bool {
        let motif = NSPredicate(format: "label CONTAINS[c] 'Essai sur iPhone' OR identifier == 'NotificationShortLookView'")
        let n = accueil.descendants(matching: .any).matching(motif).firstMatch
        for k in 1...14 {
            guard n.waitForExistence(timeout: 20) else { print("ADRESSE APPLE essai", k, "pas de bannière"); continue }
            let f = n.frame; print("ADRESSE APPLE essai", k, "bannière", f)
            guard f.width > 50, f.minY >= 0 else { continue }
            accueil.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
            if titre.waitForExistence(timeout: 12) { return true }
        }
        return false
    }
    // Sans société choisie, le site demande d'abord la société, et annonce « Ensuite, vous irez à « Actualités » »
    var titre: XCUIElement { app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'vous irez à' OR label CONTAINS 'Le groupe d’abord, puis votre société'")).firstMatch }

    func testNotification() {
        app.launch()
        bouton("Non merci", 150).tap(); photo("question")
        bouton("Me prévenir").tap()
        let alerte = accueil.alerts.firstMatch
        XCTAssertTrue(alerte.waitForExistence(timeout: 40), "iPhone ne demande pas l'autorisation"); photo("autorisation")
        for nom in ["Allow", "Autoriser"] where alerte.buttons[nom].exists { alerte.buttons[nom].tap(); break }
        let fait = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'C’est fait'")).firstMatch
        // Un téléphone simulé n'obtient pas toujours d'adresse d'Apple : on le note, et la suite reste à vérifier
        let ok = fait.waitForExistence(timeout: 12); photo("accepte"); print("ADRESSE APPLE", ok ? "reçue" : "absente sur ce téléphone simulé")
        for t in app.webViews.staticTexts.allElementsBoundByIndex.prefix(40) where t.label.count > 20 { print("LU", t.label.prefix(120)) }
        XCUIDevice.shared.press(.home); sleep(4)
        XCTAssertTrue(toucherNotification(), "page non ouverte, application en arrière-plan"); print("ADRESSE APPLE : page ouverte, application en arrière-plan"); photo("page en arriere-plan")
        // La fermeture est faite de l'extérieur : depuis l'essai, elle échoue parfois
        XCUIDevice.shared.press(.home); sleep(2); FileManager.default.createFile(atPath: "/tmp/fermer", contents: nil); sleep(12)
        XCTAssertTrue(toucherNotification(), "page non ouverte, application fermée"); print("ADRESSE APPLE : page ouverte, application fermée"); photo("page au demarrage")
        // L'écran rouge du lancement peut encore couvrir la page : elle doit être visible et utilisable quelques secondes plus tard
        sleep(8); photo("page au demarrage, huit secondes plus tard")
        XCTAssertTrue(titre.exists && titre.isHittable, "page lue mais pas affichée, application fermée"); print("ADRESSE APPLE : page affichée, application fermée")
        guard ok else { return }
        bouton("Ne plus me prévenir").tap(); sleep(6); photo("arrete")
        XCTAssertTrue(app.webViews.buttons["Me prévenir"].firstMatch.waitForExistence(timeout: 20), "l'arrêt n'a pas marché")
    }
}
