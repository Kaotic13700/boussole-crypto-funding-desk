import UIKit
import UserNotifications

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken jeton: Data) {
        Notifications.recu(jeton.map { String(format: "%02x", $0) }.joined())
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError erreur: Error) { Notifications.recu(nil) }
}

/// Une notification de la messagerie « Bugs et idées » : affichée même quand l'application est ouverte, et qui ouvre la messagerie quand on la touche.
extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ centre: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler fin: @escaping (UNNotificationPresentationOptions) -> Void) {
        fin(Notifications.ecran?.surMessagerie == true ? [] : [.banner, .list, .sound])
    }

    func userNotificationCenter(_ centre: UNUserNotificationCenter, didReceive reponse: UNNotificationResponse, withCompletionHandler fin: @escaping () -> Void) {
        if let ecran = Notifications.ecran { ecran.aller(Site.page("atelier")) } else { Notifications.aOuvrir = Site.page("atelier") }
        fin()
    }
}

/// L'autorisation n'est demandée que si la personne touche « Activer » dans la messagerie. Le jeton est remis au site, qui le range avec l'appareil du compte.
@MainActor
enum Notifications {
    static weak var ecran: EcranSite?
    static var aOuvrir: URL?
    private static var attente: [(String?) -> Void] = []

    static func activer(_ fin: @escaping (String?) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { permis, _ in
            DispatchQueue.main.async {
                guard permis else { return fin(nil) }
                attente.append(fin)
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    static func recu(_ jeton: String?) {
        let demandes = attente
        attente = []
        demandes.forEach { $0(jeton) }
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var ecran: EcranSite? { window?.rootViewController as? EcranSite }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }
        // Ouverture par un raccourci de l'icône, par un lien ou par un QR code
        let depart = options.shortcutItem.map { Site.page($0.type) } ?? options.userActivities.compactMap(\.webpageURL).first ?? Notifications.aOuvrir ?? Site.accueil
        let fenetre = UIWindow(windowScene: scene)
        let ecran = EcranSite(depart: options.notificationResponse == nil ? depart : Site.page("atelier"))
        Notifications.ecran = ecran
        fenetre.rootViewController = ecran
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
