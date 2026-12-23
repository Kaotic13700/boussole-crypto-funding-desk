import AVFoundation
import Speech

/// La dictée de l'iPhone, pour poser sa question à voix haute. Le texte est rendu au site au fil de la parole.
/// Quand l'appareil sait reconnaître le français lui-même, la voix n'en sort pas. Aucun enregistrement n'est gardé.
@MainActor
final class Dictee {
    /// texte, terminé, code d'erreur
    typealias Retour = (String, Bool, String) -> Void
    private let moteur = AVAudioEngine()
    private var demande: SFSpeechAudioBufferRecognitionRequest?
    private var tache: SFSpeechRecognitionTask?
    private var retour: Retour?
    private var texte = ""
    private var garde: Timer?

    var active: Bool { retour != nil }

    func commencer(_ retour: @escaping Retour) async -> Bool {
        arreter()
        let voix = await withCheckedContinuation { suite in SFSpeechRecognizer.requestAuthorization { suite.resume(returning: $0 == .authorized) } }
        guard voix else { return false }
        let micro = await withCheckedContinuation { suite in AVAudioSession.sharedInstance().requestRecordPermission { suite.resume(returning: $0) } }
        guard micro else { return false }
        self.retour = retour
        texte = ""
        guard let oreille = SFSpeechRecognizer(locale: Locale(identifier: "fr-FR")), oreille.isAvailable else { finir("network"); return true }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let demande = SFSpeechAudioBufferRecognitionRequest()
            demande.shouldReportPartialResults = true
            demande.requiresOnDeviceRecognition = oreille.supportsOnDeviceRecognition
            demande.taskHint = .search
            self.demande = demande
            let entree = moteur.inputNode, format = entree.outputFormat(forBus: 0)
            guard format.sampleRate > 0 else { finir("audio-capture"); return true }
            entree.installTap(onBus: 0, bufferSize: 1024, format: format) { tampon, _ in demande.append(tampon) }
            moteur.prepare()
            try moteur.start()
        } catch {
            finir("audio-capture")
            return true
        }
        tache = oreille.recognitionTask(with: demande!) { [weak self] resultat, erreur in
            let lu = resultat?.bestTranscription.formattedString, fini = resultat?.isFinal ?? false, rate = erreur != nil
            Task { @MainActor in self?.recevoir(lu, fini, rate) }
        }
        armer(9)
        return true
    }

    /// La personne a fini, ou un silence s'est installé : on laisse la phrase se terminer
    func arreter() {
        guard active else { return }
        garde?.invalidate()
        couper()
        demande?.endAudio()
        garde = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in Task { @MainActor in self?.finir("") } }
    }

    private func recevoir(_ lu: String?, _ fini: Bool, _ rate: Bool) {
        guard active else { return }
        if let lu, !lu.isEmpty { texte = lu; retour?(lu, false, "") }
        if fini || rate { finir(texte.isEmpty ? "no-speech" : "") } else if demande != nil, moteur.isRunning { armer(texte.isEmpty ? 9 : 2.4) }
    }

    private func armer(_ delai: TimeInterval) {
        garde?.invalidate()
        garde = Timer.scheduledTimer(withTimeInterval: delai, repeats: false) { [weak self] _ in Task { @MainActor in self?.arreter() } }
    }

    private func couper() {
        guard moteur.isRunning else { return }
        moteur.stop()
        moteur.inputNode.removeTap(onBus: 0)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func finir(_ erreur: String) {
        garde?.invalidate()
        couper()
        tache?.cancel()
        tache = nil
        demande = nil
        let rendre = retour
        retour = nil
        rendre?(texte, true, erreur)
    }
}
