import SafariServices
import UIKit
// Petite application d'essai : ouvre une page dans la fenêtre Safari d'une application.
@main final class A: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let f = UIWindow(frame: UIScreen.main.bounds), v = UIViewController()
        v.view.backgroundColor = .white; f.rootViewController = v; f.makeKeyAndVisible(); window = f
        let u = URL(string: ProcessInfo.processInfo.environment["ADR"] ?? "http://localhost:8000/")!
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { v.present(SFSafariViewController(url: u), animated: false) }
        return true
    }
}
