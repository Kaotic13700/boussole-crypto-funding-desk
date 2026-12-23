import AVFoundation
import Speech

/// La dictée de l'iPhone, pour poser sa question à voix haute. Le texte est rendu au site au fil de la parole.
/// L'iPhone essaie d'abord de reconnaître le français lui-même. S'il n'a pas encore téléchargé la voix française, il passe par Apple.
/// Aucun enregistrement n'est gardé.
@MainActor
final class Dictee {
    /// texte, terminé, code d'erreur
    typealias Retour = (String, Bool, String) -> Void
    private let moteur = AVAudioEngine()
    private var oreille: SFSpeechRecognizer?
    private var demande: SFSpeechAudioBufferRecognitionRequest?
    private var tache: SFSpeechRecognitionTask?
    private var retour: Retour?
    private var texte = ""
    private var garde: Timer?
    private var essai = 0

    var active: Bool { retour != nil }

    func commencer(_ retour: @escaping Retour) async -> Bool {
        if active { finir("aborted") }
        let voix = await withCheckedContinuation { suite in SFSpeechRecognizer.requestAuthorization { suite.resume(returning: $0 == .authorized) } }
        guard voix else { return false }
        let micro = await withCheckedContinuation { suite in AVAudioSession.sharedInstance().requestRecordPermission { suite.resume(returning: $0) } }
        guard micro else { return false }
        self.retour = retour
        texte = ""
        guard let oreille = SFSpeechRecognizer(locale: Locale(identifier: "fr-FR")) ?? SFSpeechRecognizer() else { finir("network"); return true }
        self.oreille = oreille
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            finir("audio-capture")
            return true
        }
        ecouter(surAppareil: oreille.supportsOnDeviceRecognition)
        return true
    }

    /// Une écoute. Si l'appareil échoue aussitôt, une deuxième part par Apple, sans que la personne ait à recommencer.
    private func ecouter(surAppareil: Bool) {
        guard active, let oreille else { return }
        essai += 1
        let numero = essai
        let demande = SFSpeechAudioBufferRecognitionRequest()
        demande.shouldReportPartialResults = true
        demande.requiresOnDeviceRecognition = surAppareil
        demande.taskHint = .dictation
        demande.contextualStrings = ["Daher", "CGT", "CSE", "NAO", "RTT", "astreinte", "prime d’équipe", "treizième mois", "compte épargne temps"]
        self.demande = demande
        let entree = moteur.inputNode
        entree.removeTap(onBus: 0)
        let format = entree.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { finir("audio-capture"); return }
        entree.installTap(onBus: 0, bufferSize: 1024, format: format) { tampon, _ in demande.append(tampon) }
        do {
            moteur.prepare()
            if !moteur.isRunning { try moteur.start() }
        } catch {
            finir("audio-capture")
            return
        }
        tache = oreille.recognitionTask(with: demande) { [weak self] resultat, erreur in
            let lu = resultat?.bestTranscription.formattedString, fini = resultat?.isFinal ?? false
            let probleme = erreur.map { $0 as NSError }
            let domaine = probleme?.domain ?? "", code = probleme?.code ?? 0
            Task { @MainActor in self?.recevoir(numero, lu, fini, domaine, code, surAppareil) }
        }
        armer(12)
    }

    /// La personne a fini, ou un silence s'est installé : on laisse la phrase se terminer
    func arreter() {
        guard active else { return }
        garde?.invalidate()
        couper()
        demande?.endAudio()
        garde = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in Task { @MainActor in self?.finir("") } }
    }

    private func recevoir(_ numero: Int, _ lu: String?, _ fini: Bool, _ domaine: String, _ code: Int, _ surAppareil: Bool) {
        // Une réponse en retard d'une écoute déjà remplacée ne compte pas
        guard active, numero == essai else { return }
        if let lu, !lu.isEmpty { texte = lu; retour?(lu, false, "") }
        if !domaine.isEmpty {
            // Rien lu, micro encore ouvert : la voix française manque sur l'appareil, on passe par Apple
            if texte.isEmpty, surAppareil, moteur.isRunning {
                tache?.cancel()
                ecouter(surAppareil: false)
                return
            }
            finir(texte.isEmpty ? Self.raison(domaine, code) : "")
        } else if fini {
            finir(texte.isEmpty ? "no-speech" : "")
        } else if moteur.isRunning {
            armer(texte.isEmpty ? 12 : 2.4)
        }
    }

    private static func raison(_ domaine: String, _ code: Int) -> String {
        if domaine == "kLSRErrorDomain", code == 201 { return "dictee-coupee" }
        if domaine == "kAFAssistantErrorDomain", [203, 216, 1110].contains(code) { return "no-speech" }
        return "network"
    }

    private func armer(_ delai: TimeInterval) {
        garde?.invalidate()
        garde = Timer.scheduledTimer(withTimeInterval: delai, repeats: false) { [weak self] _ in Task { @MainActor in self?.arreter() } }
    }

    private func couper() {
        moteur.inputNode.removeTap(onBus: 0)
        if moteur.isRunning { moteur.stop() }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func finir(_ erreur: String) {
        garde?.invalidate()
        essai += 1
        couper()
        tache?.cancel()
        tache = nil
        demande = nil
        let rendre = retour
        retour = nil
        rendre?(texte, true, erreur)
    }
}
