import Foundation

/// Resumo de um dia para a revisão da semana. Só números e nomes de apps, nunca títulos.
struct DaySummary: Codable {
    var date: String                 // AAAA-MM-DD
    var goalMinutes = 0              // tempo nos objetivos (motor de contexto)
    var otherMinutes = 0             // tempo fora dos objetivos
    var otherApps: [String: Int] = [:]
    var goalsDone = 0
    var goalsTotal = 0
    var nudgesByHour: [Int: Int] = [:]   // hora (0–23) → avisos de dispersão
}

/// Últimos 14 dias. Apaga o resto sozinho.
final class WeekHistory {
    private let key = "norte.week"
    private(set) var days: [DaySummary] = []

    init() {
        if let d = UserDefaults.standard.data(forKey: key),
           let v = try? JSONDecoder().decode([DaySummary].self, from: d) { days = v }
    }

    private func save() {
        days = Array(days.sorted { $0.date < $1.date }.suffix(14))
        if let d = try? JSONEncoder().encode(days) { UserDefaults.standard.set(d, forKey: key) }
    }

    private func update(_ date: String, _ change: (inout DaySummary) -> Void) {
        var s = days.first { $0.date == date } ?? DaySummary(date: date)
        change(&s)
        days.removeAll { $0.date == date }
        days.append(s)
        save()
    }

    /// Chamado a cada 15 s com o estado do dia.
    func record(_ ledger: TimeLedger, goals: [Goal]) {
        update(ledger.date) { s in
            s.goalMinutes = Int((ledger.goals.values.reduce(0, +) / 60).rounded())
            s.otherMinutes = Int((ledger.other.values.reduce(0, +) / 60).rounded())
            s.otherApps = ledger.other.mapValues { Int(($0 / 60).rounded()) }.filter { $0.value > 0 }
            s.goalsTotal = goals.count
            s.goalsDone = goals.filter(\.done).count
        }
    }

    func nudge(at date: Date = Date()) {
        let h = Calendar.current.component(.hour, from: date)
        update(DayLogic.key(date)) { $0.nudgesByHour[h, default: 0] += 1 }
    }

    /// Os últimos 7 dias (do mais antigo para hoje), com dias vazios onde não houve uso.
    func lastWeek(now: Date = Date()) -> [DaySummary] {
        (0..<7).reversed().map { back in
            let d = Calendar.current.date(byAdding: .day, value: -back, to: now) ?? now
            let k = DayLogic.key(d)
            return days.first { $0.date == k } ?? DaySummary(date: k)
        }
    }
}

/// Números da semana, prontos para a vista.
struct WeekReport {
    let days: [DaySummary]
    var goalMinutes: Int { days.map(\.goalMinutes).reduce(0, +) }
    var otherMinutes: Int { days.map(\.otherMinutes).reduce(0, +) }
    var goalsDone: Int { days.map(\.goalsDone).reduce(0, +) }
    var goalsTotal: Int { days.map(\.goalsTotal).reduce(0, +) }
    var nudges: Int { days.flatMap { $0.nudgesByHour.values }.reduce(0, +) }
    var onGoalsPct: Int { goalMinutes + otherMinutes > 0 ? Int((100 * Double(goalMinutes) / Double(goalMinutes + otherMinutes)).rounded()) : 0 }

    var topApps: [(app: String, minutes: Int)] {
        var total: [String: Int] = [:]
        for d in days { for (a, m) in d.otherApps { total[a, default: 0] += m } }
        return total.sorted { $0.value > $1.value }.prefix(4).map { (app: $0.key, minutes: $0.value) }
    }

    /// Hora com mais avisos (só se houver pelo menos 3 avisos na semana).
    var peakHour: Int? {
        var byHour: [Int: Int] = [:]
        for d in days { for (h, n) in d.nudgesByHour { byHour[h, default: 0] += n } }
        guard byHour.values.reduce(0, +) >= 3 else { return nil }
        return byHour.max { $0.value < $1.value }?.key
    }

    var isEmpty: Bool { goalMinutes + otherMinutes == 0 && goalsTotal == 0 }
}
