import Foundation

enum EngineEvent { case switches, distraction, stuck, pause }

/// Motor de deriva. Tudo em memória, nada é escrito em disco.
/// Espelha extension/drift.js (testado em Node: tests/drift.test.mjs).
final class DriftEngine {
    var level = 2
    private let t = Core.shared.timing

    private var switches: [Date] = []
    private var distractSince: Date?
    private var onTask = false
    private var lastNudge: Date?
    private var streak = 0
    private var stuckFired = false
    private var activeSince: Date?
    private var lastBreakNudge: Date?
    private var snoozeUntil: Date?
    private(set) var nudges = 0

    var activeMinutes: Int {
        guard let a = activeSince else { return 0 }
        return Int(Date().timeIntervalSince(a) / 60)
    }

    func reset(now: Date = Date()) {
        switches = []; distractSince = nil; onTask = false; lastNudge = nil; streak = 0; nudges = 0
        stuckFired = false; activeSince = now; lastBreakNudge = nil; snoozeUntil = nil
    }

    // MARK: silêncio (não gasta avisos nem mexe no recuo)

    func isSnoozed(now: Date = Date()) -> Bool { (snoozeUntil ?? .distantPast) > now }
    func snooze(now: Date = Date()) { snoozeUntil = now.addingTimeInterval(t.snooze) }
    func unsnooze() { snoozeUntil = nil }

    /// "Faz parte da tarefa": o último aviso foi um falso alarme. Desfaz o recuo e limpa a contagem.
    func forgive() {
        if streak > 0 { streak -= 1 }
        lastNudge = nil
        distractSince = nil
        switches = []
    }

    // MARK: sinais

    /// onTask = o título da janela tem a ver com a tarefa (motor de contexto).
    func appActivated(_ cls: AppClass, onTask: Bool = false, now: Date = Date()) {
        self.onTask = onTask
        if cls != .work { switches.append(now) }
        switches = switches.filter { now.timeIntervalSince($0) < t.switchMemory }
        distractSince = (cls == .distraction) ? (distractSince ?? now) : nil
    }

    /// idle = segundos sem teclado/rato. front = classe da app em primeiro plano.
    func tick(idle: TimeInterval, front: AppClass, now: Date = Date()) -> EngineEvent? {
        let lv = Core.shared.level(level)

        if idle < t.activeIdle {
            stuckFired = false
            if activeSince == nil { activeSince = now }
        }
        if idle >= t.pauseIdle { activeSince = nil } // parar 3+ min conta como pausa
        if let l = lastNudge, now.timeIntervalSince(l) > t.streakReset { streak = 0 }

        if isSnoozed(now: now) { return nil }

        // Preso: parado (mas não ausente), a olhar para algo que não é distração.
        // A ler algo da própria tarefa, espera mais (ler não é estar preso).
        let stuckAfter = onTask ? max(lv.stuck, t.readingStuck) : lv.stuck
        if idle >= stuckAfter, idle < t.away, !stuckFired, front != .distraction {
            stuckFired = true
            return .stuck
        }

        // Hiperfoco longo sem pausa.
        if let a = activeSince, now.timeIntervalSince(a) >= t.breakAfter,
           lastBreakNudge.map({ now.timeIntervalSince($0) >= t.breakAfter }) ?? true {
            lastBreakNudge = now
            return .pause
        }

        // Deriva, com recuo automático: cada aviso seguido duplica a espera.
        let cooldown = lv.cooldown * pow(2, Double(min(streak, t.maxBackoffSteps)))
        if let l = lastNudge, now.timeIntervalSince(l) < cooldown { return nil }

        let recent = switches.filter { now.timeIntervalSince($0) <= t.switchWindow }
        var event: EngineEvent?
        if recent.count >= lv.switches { event = .switches }
        else if let s = distractSince, now.timeIntervalSince(s) >= lv.distraction { event = .distraction }

        if event != nil { lastNudge = now; streak += 1; switches = []; nudges += 1 }
        return event
    }
}
