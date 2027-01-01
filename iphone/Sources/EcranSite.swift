import SafariServices
import UIKit
import WebKit

/// Le site de la CGT Daher en plein écran, complété par ce que l'iPhone sait mieux faire :
/// dicter une question, partager un document, imprimer, et prévenir clairement quand il n'y a pas de réseau.
final class EcranSite: UIViewController {
    private let depart: URL
    private var web: WKWebView!
    private lazy var panne = EcranPanne { [weak self] in self?.recharger() }
    private var fichier: URL?
    private lazy var dictee = Dictee()

    init(depart: URL) { self.depart = depart; super.init(nibName: nil, bundle: nil) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "Fond")
        let reglages = WKWebViewConfiguration()
        // Seul cgt-daher.fr s'affiche ici : c'est aussi ce qui permet au site de marcher sans réseau
        reglages.limitsNavigationsToAppBoundDomains = true
        reglages.allowsInlineMediaPlayback = true
        reglages.userContentController.addUserScript(WKUserScript(source: Pont.debut, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        reglages.userContentController.addScriptMessageHandler(MessagerFaible(self), contentWorld: .page, name: "iphone")
        web = WKWebView(frame: .zero, configuration: reglages)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.contentInsetAdjustmentBehavior = .never
        // Plein écran : le bandeau rouge monte jusqu'en haut, sous l'heure et la batterie. Le site connaît la place à laisser.
        poser(web, haut: view.topAnchor)
        web.load(URLRequest(url: depart))
    }

    func aller(_ adresse: URL) {
        loadViewIfNeeded()
        if Site.estANous(adresse) { web.load(URLRequest(url: adresse)) } else { sortir(adresse) }
    }

    /// La messagerie est à l'écran : pas de bandeau par-dessus
    var surMessagerie: Bool { UIApplication.shared.applicationState == .active && web?.url?.fragment == "atelier" }

    private func recharger() { panne.view.removeFromSuperview(); web.load(URLRequest(url: web.url ?? depart)) }

    private func poser(_ vue: UIView, haut: NSLayoutYAxisAnchor) {
        vue.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(vue)
        NSLayoutConstraint.activate([
            vue.topAnchor.constraint(equalTo: haut), vue.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            vue.leadingAnchor.constraint(equalTo: view.leadingAnchor), vue.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
    }

    /// Téléphone, message et mail partent dans leur application. Les autres sites s'ouvrent dans Safari, au-dessus.
    private func sortir(_ adresse: URL) {
        // La page de l'application s'ouvre directement dans l'App Store
        if adresse.scheme == "https", adresse.host == "apps.apple.com" { UIApplication.shared.open(adresse) }
        else if ["http", "https"].contains(adresse.scheme ?? "") { present(SFSafariViewController(url: adresse), animated: true) }
        else if ["tel", "mailto", "sms"].contains(adresse.scheme ?? "") { UIApplication.shared.open(adresse) }
    }

    private func partager(_ elements: [Any]) {
        let feuille = UIActivityViewController(activityItems: elements, applicationActivities: nil)
        feuille.popoverPresentationController?.sourceView = view
        feuille.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        present(feuille, animated: true)
    }
}

// MARK: - Navigation

extension EcranSite: WKNavigationDelegate {
    func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let adresse = action.request.url else { return decisionHandler(.cancel) }
        if action.shouldPerformDownload { return decisionHandler(.download) }
        if Site.estANous(adresse) || ["about", "blob", "data"].contains(adresse.scheme ?? "") { return decisionHandler(.allow) }
        decisionHandler(.cancel)
        sortir(adresse)
    }

    func webView(_ web: WKWebView, decidePolicyFor reponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        decisionHandler(reponse.canShowMIMEType ? .allow : .download)
    }

    func webView(_ web: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { download.delegate = self }
    func webView(_ web: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { download.delegate = self }

    func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) { panne.view.removeFromSuperview() }

    func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError erreur: Error) {
        let code = (erreur as NSError).code
        // Demande annulée ou transformée en téléchargement : ce n'est pas une panne
        if code == NSURLErrorCancelled || code == 102 { return }
        poser(panne.view, haut: view.topAnchor)
    }

    func webViewWebContentProcessDidTerminate(_ web: WKWebView) { web.reload() }
}

extension EcranSite: WKDownloadDelegate {
    func download(_ download: WKDownload, decideDestinationUsing reponse: URLResponse, suggestedFilename nom: String, completionHandler: @escaping (URL?) -> Void) {
        let dossier = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try? FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        fichier = dossier.appendingPathComponent(nom)
        completionHandler(fichier)
    }
    func downloadDidFinish(_ download: WKDownload) { if let fichier { partager([fichier]) } }
}

// MARK: - Fenêtres du site, liens et appareil photo

extension EcranSite: WKUIDelegate {
    func webView(_ web: WKWebView, createWebViewWith reglages: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let adresse = action.request.url { aller(adresse) }
        return nil
    }

    func webView(_ web: WKWebView, runJavaScriptAlertPanelWithMessage texte: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let boite = UIAlertController(title: nil, message: texte, preferredStyle: .alert)
        boite.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        present(boite, animated: true)
    }

    func webView(_ web: WKWebView, runJavaScriptConfirmPanelWithMessage texte: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let boite = UIAlertController(title: nil, message: texte, preferredStyle: .alert)
        boite.addAction(UIAlertAction(title: "Annuler", style: .cancel) { _ in completionHandler(false) })
        boite.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        present(boite, animated: true)
    }

    func webView(_ web: WKWebView, requestMediaCapturePermissionFor origine: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origine.host == Site.hote ? .grant : .deny)
    }
}

// MARK: - Demandes du site à l'iPhone

extension EcranSite: WKScriptMessageHandlerWithReply {
    func userContentController(_ controleur: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?) -> Void) {
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.host == Site.hote, let demande = message.body as? String else { return replyHandler(nil, "refus") }
        switch demande {
        case "imprimer":
            let impression = UIPrintInteractionController.shared
            impression.printFormatter = web.viewPrintFormatter()
            impression.present(animated: true)
            replyHandler(true, nil)
        case "dicter":
            Task { @MainActor in
                let permis = await dictee.commencer { [weak self] texte, fini, erreur in
                    self?.web.callAsyncJavaScript("window.dicteeCGT?.(texte, fini, erreur)", arguments: ["texte": texte, "fini": fini, "erreur": erreur], in: nil, in: .page)
                }
                replyHandler(permis ? true : nil, permis ? nil : "refus")
            }
        case "dicter-fin":
            dictee.arreter()
            replyHandler(true, nil)
        case "notifications":
            Notifications.activer { jeton in replyHandler(jeton, jeton == nil ? "refus-appareil" : nil) }
        default:
            replyHandler(nil, "inconnu")
        }
    }
}

/// Évite que la page garde l'écran en mémoire
private final class MessagerFaible: NSObject, WKScriptMessageHandlerWithReply {
    private weak var cible: WKScriptMessageHandlerWithReply?
    init(_ cible: WKScriptMessageHandlerWithReply) { self.cible = cible }
    func userContentController(_ controleur: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?) -> Void) {
        guard let cible else { return replyHandler(nil, "ferme") }
        cible.userContentController(controleur, didReceive: message, replyHandler: replyHandler)
    }
}
