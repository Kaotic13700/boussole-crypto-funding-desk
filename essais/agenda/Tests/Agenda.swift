import XCTest
// Parcours d'un salarié dans l'application, avec un profil inventé : entrer, toucher « Ajouter à mon calendrier », autoriser, tout ajouter.
final class Agenda: XCTestCase {
    func ecran(_ n: String) {
        let d = XCUIScreen.main.screenshot().pngRepresentation
        try? d.write(to: URL(fileURLWithPath: "/tmp/ecrans/\(n).png"))
    }
    func testAjouter() {
        let a = XCUIApplication(); a.launch(); sleep(12); ecran("1-ouverture")
        let entrer = a.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Entrer chez'")).firstMatch
        if entrer.waitForExistence(timeout: 20) { entrer.tap() }
        sleep(4); ecran("2-accueil")
        let b = a.webViews.buttons["Ajouter à mon calendrier"].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 20)); print("BOUTON", b.frame, b.isHittable)
        for _ in 0..<25 where !b.isHittable { a.swipeUp() }
        ecran("3-bouton"); b.tap(); sleep(10); ecran("4-page")
        let s = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for z in [a, s] { for m in ["Autoriser", "Allow"] where z.buttons[m].firstMatch.exists { z.buttons[m].firstMatch.tap(); break } }
        sleep(8); ecran("5-dates"); print("BOUTONS", a.buttons.allElementsBoundByIndex.map(\.label))
        for m in ["Tout ajouter", "Add All"] where a.buttons[m].firstMatch.exists { a.buttons[m].firstMatch.tap(); break }
        sleep(6); ecran("6-ajout"); print("BOUTONS2", a.buttons.allElementsBoundByIndex.map(\.label))
    }
}
