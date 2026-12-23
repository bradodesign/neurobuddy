import Foundation

extension Bundle {
    /// As frases, vozes e ícones. Dentro da app estão em Contents/Resources, o único sítio que se pode assinar.
    static let norte: Bundle = {
        if let url = Bundle.main.resourceURL?.appendingPathComponent("Norte_Norte.bundle"), let b = Bundle(url: url) { return b }
        return .module   // a correr sem .app, com "swift run"
    }()
}

/// Limiares, tempos e frases partilhados com a extensão.
/// Fonte: shared/core.json → copiado para Resources/ por scripts/sync.sh.
/// Tempos em segundos.
struct Core: Decodable {
    struct Level: Decodable {
        let switches: Int
        let distraction: TimeInterval
        let cooldown: TimeInterval
        let stuck: TimeInterval
    }
    struct Timing: Decodable {
        let switchWindow: TimeInterval
        let switchMemory: TimeInterval
        let away: TimeInterval
        let breakAfter: TimeInterval
        let pauseIdle: TimeInterval
        let activeIdle: TimeInterval
        let streakReset: TimeInterval
        let maxBackoffSteps: Int
        let ambient: TimeInterval
        let snooze: TimeInterval
        let readingStuck: TimeInterval
    }
    struct ContextSettings: Decodable {
        let otherGoalAfter: TimeInterval
        let forgotSessionAfter: TimeInterval
        let pollSeconds: TimeInterval
    }
    struct SessionSettings: Decodable {
        let minutes: [Int]
        let defaultMinutes: Int
    }
    struct DaySettings: Decodable {
        let maxGoals: Int
        let closeHour: Int
    }

    let version: String
    let appName: String
    let levels: [String: Level]
    let timing: Timing
    let session: SessionSettings
    let day: DaySettings
    let context: ContextSettings
    let phrases: [String: [String]]

    func level(_ n: Int) -> Level { levels[String(n)] ?? levels["2"]! }

    static let shared: Core = {
        guard let url = Bundle.norte.url(forResource: "core", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            fatalError("Norte: Resources/core.json is missing. Run `sh scripts/sync.sh` in the norte folder.")
        }
        do { return try JSONDecoder().decode(Core.self, from: data) }
        catch { fatalError("Norte: invalid core.json: \(error)") }
    }()
}
