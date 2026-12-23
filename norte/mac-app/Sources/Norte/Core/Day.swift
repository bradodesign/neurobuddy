import Foundation

/// Modos do dia: Arranque → Foco → Fecho. O Fecho de hoje alimenta o Arranque de amanhã.
/// Espelha extension/day.js (testado em Node: tests/day.test.mjs).

struct Goal: Codable, Equatable {
    var text: String
    var done = false
}

struct DayPlan: Codable {
    var date: String
    var goals: [Goal]
    var closed = false
}

struct Carry: Codable {
    var from: String
    var nextStep: String
    var open: String
}

/// Onde a pessoa ia: a última tarefa que parou a meio, hoje. Espelha extension/left.js.
struct LeftOff: Codable {
    var task: String
    var at: Date
    var left: Int      // minutos que faltavam
    var date: String

    /// Só serve no próprio dia, e se o objetivo ainda não ficou feito.
    func isOpen(_ p: DayPlan?, now: Date) -> Bool {
        guard date == DayLogic.key(now), p?.closed != true else { return false }
        return !(p?.goals.contains { $0.text == task && $0.done } ?? false)
    }
}

enum DayLogic {
    /// O dia só vira a esta hora: quem trabalha depois da meia-noite ainda está no mesmo dia. Igual a core.json → day.startHour.
    static let startHour = 5

    /// Data local AAAA-MM-DD (o dia é o teu, não UTC).
    static func key(_ now: Date = Date()) -> String {
        let cal = Calendar.current
        let late = cal.component(.hour, from: now) < startHour
        let d = late ? (cal.date(byAdding: .day, value: -1, to: now) ?? now) : now
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func clean(_ list: [String]) -> [String] {
        Array(list.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(Core.shared.day.maxGoals))
    }

    /// Arranque: 0 a 3 objetivos. Saltar = plano vazio (não volta a perguntar hoje).
    static func newPlan(_ goals: [String], now: Date = Date()) -> DayPlan {
        DayPlan(date: key(now), goals: clean(goals).map { Goal(text: $0) })
    }

    static func isToday(_ p: DayPlan?, now: Date = Date()) -> Bool { p?.date == key(now) }
    static func needsMorning(_ p: DayPlan?, now: Date = Date()) -> Bool { !isToday(p, now: now) }

    /// O primeiro passo deixado no Fecho; se não fechaste, o que ficou por fazer.
    static func seedGoals(prev: DayPlan?, carry: Carry?) -> [String] {
        if let n = carry?.nextStep, !n.isEmpty { return clean([n]) }
        if let p = prev, !p.closed { return clean(p.goals.filter { !$0.done }.map(\.text)) }
        return []
    }

    static func shouldPromptClose(_ p: DayPlan?, now: Date = Date(), closeHour: Int) -> Bool {
        guard let p, isToday(p, now: now), !p.closed else { return false }
        return Calendar.current.component(.hour, from: now) >= closeHour
    }

    static func close(_ p: DayPlan?, done: Set<Int>, open: String, nextStep: String,
                      now: Date = Date()) -> (DayPlan, Carry) {
        var plan = p ?? newPlan([], now: now)
        for i in plan.goals.indices where done.contains(i) { plan.goals[i].done = true }
        plan.closed = true
        let carry = Carry(from: plan.date,
                          nextStep: nextStep.trimmingCharacters(in: .whitespacesAndNewlines),
                          open: open.trimmingCharacters(in: .whitespacesAndNewlines))
        return (plan, carry)
    }
}

/// Guarda só o plano de hoje e o primeiro passo de amanhã (o que tu escreveste). Nada sobre o que fazes.
final class DayStore {
    private let planKey = "norte.plan"
    private let carryKey = "norte.carry"
    private let leftKey = "norte.left"

    var plan: DayPlan? { didSet { write(plan, planKey) } }
    var carry: Carry? { didSet { write(carry, carryKey) } }
    var left: LeftOff? { didSet { write(left, leftKey) } }

    init() {
        plan = Self.read(planKey)
        carry = Self.read(carryKey)
        left = Self.read(leftKey)
    }

    var today: DayPlan? { DayLogic.isToday(plan) ? plan : nil }

    private static func read<T: Decodable>(_ key: String) -> T? {
        guard let d = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: d)
    }

    private func write<T: Encodable>(_ value: T?, _ key: String) {
        guard let value, let d = try? JSONEncoder().encode(value) else {
            UserDefaults.standard.removeObject(forKey: key); return
        }
        UserDefaults.standard.set(d, forKey: key)
    }
}
