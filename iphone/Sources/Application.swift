import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { true }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var ecran: EcranSite? { window?.rootViewController as? EcranSite }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        // Ouverture par un raccourci de l'icône, par un lien ou par un QR code
        let depart = options.shortcutItem.map { Site.page($0.type) } ?? options.userActivities.compactMap(\.webpageURL).first ?? Site.accueil
        let fenetre = UIWindow(windowScene: scene)
        fenetre.rootViewController = EcranSite(depart: depart)
        fenetre.makeKeyAndVisible()
        window = fenetre
    }

    func windowScene(_ scene: UIWindowScene, performActionFor item: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) {
        ecran?.aller(Site.page(item.type))
        completionHandler(true)
    }

    func scene(_ scene: UIScene, continue activite: NSUserActivity) {
        if let adresse = activite.webpageURL { ecran?.aller(adresse) }
    }
}

enum Site {
    static let hote = "cgt-daher.fr"
    static let accueil = URL(string: "https://cgt-daher.fr/")!
    static func page(_ nom: String) -> URL { URL(string: "https://cgt-daher.fr/#" + nom) ?? accueil }
    static func estANous(_ adresse: URL?) -> Bool { adresse?.scheme == "https" && adresse?.host == hote }
}
