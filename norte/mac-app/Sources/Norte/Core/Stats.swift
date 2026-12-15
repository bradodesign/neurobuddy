import AppKit
import Foundation

/// Contadores do mês, só neste Mac. Só números: nunca apps, sites, tarefas ou horas.
/// Nada é enviado: a pessoa exporta o relatório e decide se o manda. Espelha extension/stats.js.
struct MonthStats: Codable {
    struct Sessions: Codable { var started = 0, completed = 0, stoppedEarly = 0, plannedMin = 0 }
    struct Nudges: Codable { var drift = 0, stuck = 0, pause = 0 }
    struct Plans: Codable { var made = 0, skipped = 0, goals = 0 }
    struct Closes: Codable { var count = 0, goalsDone = 0, withNextStep = 0 }
    struct Prompts: Codable { var morning = 0, close = 0 }
    /// Respostas ao cartão de aviso. Opcional para continuar a ler meses gravados antes.
    struct Feedback: Codable { var back = 0, switched = 0; var belongs: Int? = nil }

    var activeDays: [Int] = []
    var sessions = Sessions()
    var nudges = Nudges()
    var snoozes = 0
    var plans = Plans()
    var closes = Closes()
    var prompts = Prompts()
    var feedback: Feedback?
}

enum StatEvent {
    case sessionStart(minutes: Int), sessionEnd, sessionStop
    case nudge(String), snooze
    case plan(goals: Int), close(goalsDone: Int, nextStep: Bool)
    case promptMorning, promptClose
    case nudgeBack, nudgeSwitched, nudgeBelongs
}

final class StatsStore {
    private let key = "norte.stats"
    private(set) var months: [String: MonthStats] = [:]

    init() {
        if let d = UserDefaults.standard.data(forKey: key),
           let m = try? JSONDecoder().decode([String: MonthStats].self, from: d) { months = m }
    }

    static func monthKey(_ d: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month], from: d)
        return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
    }

    static func previousMonthKey(_ d: Date = Date()) -> String {
        monthKey(Calendar.current.date(byAdding: .month, value: -1, to: d) ?? d)
    }

    func record(_ e: StatEvent, now: Date = Date()) {
        let k = Self.monthKey(now)
        var m = months[k] ?? MonthStats()
        let day = Calendar.current.component(.day, from: now)
        if !m.activeDays.contains(day) { m.activeDays.append(day) }
        switch e {
        case .sessionStart(let min): m.sessions.started += 1; m.sessions.plannedMin += min
        case .sessionEnd: m.sessions.completed += 1
        case .sessionStop: m.sessions.stoppedEarly += 1
        case .nudge(let kind):
            switch kind {
            case "drift": m.nudges.drift += 1
            case "stuck": m.nudges.stuck += 1
            case "pause": m.nudges.pause += 1
            default: break
            }
        case .snooze: m.snoozes += 1
        case .plan(let goals):
            if goals > 0 { m.plans.made += 1; m.plans.goals += goals } else { m.plans.skipped += 1 }
        case .close(let done, let next):
            m.closes.count += 1; m.closes.goalsDone += done
            if next { m.closes.withNextStep += 1 }
        case .promptMorning: m.prompts.morning += 1
        case .promptClose: m.prompts.close += 1
        case .nudgeBack: var f = m.feedback ?? MonthStats.Feedback(); f.back += 1; m.feedback = f
        case .nudgeSwitched: var f = m.feedback ?? MonthStats.Feedback(); f.switched += 1; m.feedback = f
        case .nudgeBelongs: var f = m.feedback ?? MonthStats.Feedback(); f.belongs = (f.belongs ?? 0) + 1; m.feedback = f
        }
        months[k] = m
        let keep = 3
        for old in months.keys.sorted().dropLast(keep) { months.removeValue(forKey: old) }
        if let d = try? JSONEncoder().encode(months) { UserDefaults.standard.set(d, forKey: key) }
    }

    /// Escreve norte-relatorio-AAAA-MM.json e .md em Transferências e mostra-os no Finder.
    func export(month: String, settings: [String: String]) -> URL? {
        let m = months[month] ?? MonthStats()
        func pct(_ a: Int, _ b: Int) -> Int { b == 0 ? 0 : Int((100 * Double(a) / Double(b)).rounded()) }
        let s = m.sessions, n = m.nudges, p = m.plans, c = m.closes
        let perSession = s.started == 0 ? 0 : Double(n.drift + n.stuck + n.pause) / Double(s.started)

        let text = """
        # Norte — report for \(month)

        Numbers only. No sites, apps, tasks or times.

        - Days used: \(m.activeDays.count)
        - Sessions: \(s.started) started, \(s.completed) completed (\(pct(s.completed, s.started))%), \(s.stoppedEarly) stopped early
        - Nudges: \(n.drift) drift, \(n.stuck) stuck, \(n.pause) break (\(String(format: "%.1f", perSession)) per session)
        - Snooze used: \(m.snoozes) times
        - Answers to nudges: \(m.feedback?.back ?? 0) "Going back", \(m.feedback?.belongs ?? 0) "It's part of it" (false alarms), \(m.feedback?.switched ?? 0) "I switched tasks"
        - Start: \(p.made) days with goals, \(p.skipped) skipped, \(p.goals) goals
        - Close: \(c.count) days closed (\(pct(c.count, m.activeDays.count))%), \(c.goalsDone) goals done (\(pct(c.goalsDone, p.goals))%), \(c.withNextStep) with a first step for tomorrow
        - Settings: \(settings.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", "))

        ## Answers (write here before sending)
        - Score from 1 to 5:
        - What helped:
        - What annoyed or was missing:
        """

        struct Export: Encodable {
            let norte: String, platform: String, month: String, stats: MonthStats, settings: [String: String]
        }
        let data = Export(norte: Core.shared.version, platform: "mac", month: month, stats: m, settings: settings)

        guard let dir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return nil }
        let md = dir.appendingPathComponent("norte-relatorio-\(month).md")
        let js = dir.appendingPathComponent("norte-relatorio-\(month).json")
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            try text.write(to: md, atomically: true, encoding: .utf8)
            try enc.encode(data).write(to: js)
        } catch { return nil }
        NSWorkspace.shared.activateFileViewerSelecting([md, js])
        return md
    }
}
