import Foundation

enum AppClass: String, Codable, CaseIterable {
    case work, distraction, depends
    var label: String {
        switch self {
        case .work: return "Work"
        case .distraction: return "Distraction"
        case .depends: return "Depends"
        }
    }
}

/// Palpite inicial para apps que ainda não classificaste.
enum Defaults {
    static let distraction: Set<String> = [
        "com.apple.TV", "com.spotify.client", "com.hnc.Discord", "net.whatsapp.WhatsApp",
        "ru.keepcoder.Telegram", "com.apple.MobileSMS", "com.apple.iChat", "com.apple.Music"
    ]
    static let depends: Set<String> = [
        "com.tinyspeck.slackmacgap", "com.apple.mail", "com.apple.Safari", "com.google.Chrome",
        "company.thebrowser.Browser", "org.mozilla.firefox", "com.microsoft.teams2"
    ]
    static func guess(_ bundleID: String) -> AppClass {
        if distraction.contains(bundleID) { return .distraction }
        if depends.contains(bundleID) { return .depends }
        return .work
    }
}

/// Só preferências são guardadas em disco. Nada sobre o que fazes (sem registos).
struct Prefs: Codable, Equatable {
    /// As vozes do sistema soam mal. Até haver vozes gravadas boas, o Norte não fala nem mostra estas opções.
    static let voiceReady = false

    var name = ""
    var voiceOn = false
    var voiceID: String? = nil
    var volume: Float = 0.6
    var headphonesOnly = true
    var banner = false
    var sensitivity = 2          // 1 baixa, 2 média, 3 alta
    var classes: [String: AppClass] = [:]
    var onboarded = false
    /// Opcional para continuar a ler as preferências gravadas pela v0.2.
    var closeHour: Int? = nil
    /// v0.5 (opcionais para ler preferências antigas):
    var workdays: [Int]? = nil              // 1 = domingo … 7 = sábado
    var btHeadphones: [String: Bool]? = nil // dispositivo Bluetooth → é fones? (perguntado na 1.ª vez)
    var readTitles: Bool? = nil             // ler o título da janela (motor de contexto)
    var askedTitles: Bool? = nil
    /// v1.0 (opcionais, pela mesma razão):
    var look: String? = nil                 // "light", "dark"; nil segue o Mac
    var textSize: Int? = nil                // 1 pequeno, 2 médio, 3 grande
    var tips: [String]? = nil               // dicas já vistas; nil = não mostrar dicas

    var textSizeValue: Int { textSize ?? 2 }
    var speaks: Bool { Self.voiceReady && voiceOn }

    var closeHourValue: Int { closeHour ?? Core.shared.day.closeHour }
    var workdaysValue: Set<Int> { Set(workdays ?? [2, 3, 4, 5, 6]) }
    var readTitlesValue: Bool { readTitles ?? true }

    func isWorkday(_ d: Date = Date()) -> Bool { workdaysValue.contains(Calendar.current.component(.weekday, from: d)) }

    private static let key = "norte.prefs"

    static func load() -> Prefs {
        guard let d = UserDefaults.standard.data(forKey: key),
              let p = try? JSONDecoder().decode(Prefs.self, from: d) else { return Prefs() }
        return p
    }

    func save() {
        if let d = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(d, forKey: Self.key)
        }
    }

    func cls(for bundleID: String?) -> AppClass {
        guard let b = bundleID else { return .depends }
        return classes[b] ?? Defaults.guess(b)
    }
}
