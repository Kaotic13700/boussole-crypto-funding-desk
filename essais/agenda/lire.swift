import Vision
import AppKit
for f in CommandLine.arguments.dropFirst() {
    guard let i = NSImage(contentsOfFile: f), let c = i.cgImage(forProposedRect: nil, context: nil, hints: nil) else { print(f, "illisible"); continue }
    let r = VNRecognizeTextRequest(); r.recognitionLevel = .accurate; r.recognitionLanguages = ["en-US", "fr-FR"]
    try? VNImageRequestHandler(cgImage: c).perform([r])
    print("ECRAN", f, "|", (r.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " / "))
}
