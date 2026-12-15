import AppKit

/// Do mais discreto ao mais intrusivo: ambiente → voz (com condições) → notificação (opcional).
final class Notifier {
    private let bar: MenuBar
    private let voice = Voice()
    private let bank = VoiceBank()

    /// Bluetooth desconhecido: perguntar se é fones antes de falar.
    var onAskHeadphones: ((String) -> Void)?

    init(bar: MenuBar) { self.bar = bar }

    enum Speak { case yes, no, ask(String) }

    static func shouldSpeak(_ prefs: Prefs) -> Speak {
        guard prefs.voiceOn, !AudioContext.micInUse() else { return .no }
        guard prefs.headphonesOnly else { return .yes }
        guard let out = AudioContext.output() else { return .no }
        if out.isWiredHeadphones { return .yes }
        if out.isBluetooth {
            if let known = prefs.btHeadphones?[out.name] { return known ? .yes : .no }
            return .ask(out.name)
        }
        return .no
    }

    /// voice = tipo em voice-lines.json (drift, stuck, pause, end, morning, closePrompt, closed…).
    func deliver(_ text: String, short: String, prefs: Prefs, voice kind: String? = nil) {
        // 1. Ambiente: frase curta no ícone durante uns segundos.
        bar.showAmbient(short)

        // 2. Voz: só com auscultadores (se pedido) e sem chamada a decorrer.
        switch Self.shouldSpeak(prefs) {
        case .no: break
        case .ask(let device): onAskHeadphones?(device)
        case .yes:
            // Voz gravada se houver; senão, a voz do sistema lê o texto.
            var played = false
            if let kind { played = bank.play(kind, volume: prefs.volume) }
            if !played { voice.speak(text, voiceID: prefs.voiceID, volume: prefs.volume) }
        }

        // 3. Notificação no canto: desligada por defeito.
        if prefs.banner { banner(text) }
    }

    private func banner(_ text: String) {
        func esc(_ s: String) -> String {
            s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", "display notification \"\(esc(text))\" with title \"\(Core.shared.appName)\""]
        try? p.run()
    }
}
