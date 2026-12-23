import AppKit
import CoreGraphics
import SwiftUI

struct FocusSession: Codable {
    let task: String
    let minutes: Int
    let startedAt: Date
    let endsAt: Date
}

/// Aviso no cartão flutuante (por cima do widget).
struct Nudge: Identifiable {
    enum Kind: Equatable {
        case drift, stuck, pause, closePrompt, reportReady, info
        case otherGoal(Int)        // estás a trabalhar noutro objetivo
        case forgotSession(Int)    // estás a trabalhar num objetivo sem sessão
        case ended(String)         // a sessão acabou: ficou feito?
        case askHeadphones(String) // dispositivo Bluetooth novo: é fones?
    }
    let id = UUID()
    let kind: Kind
    let text: String
    /// Tem botões de resposta?
    var asks: Bool {
        switch kind {
        case .stuck, .pause, .info: return false
        default: return true
        }
    }
    /// Avisos que esperam por resposta (não desaparecem sozinhos).
    var sticky: Bool {
        switch kind {
        case .reportReady, .askHeadphones, .ended: return true
        default: return false
        }
    }
}

struct RunningApp: Identifiable {
    let id: String   // bundle id
    let name: String
}

/// Estado e regras do Norte. As vistas (UI/Views.swift) só leem isto e chamam as ações.
/// Modos do dia: Arranque → Foco → Fecho. O Fecho de hoje alimenta o Arranque de amanhã.
final class NorteModel: ObservableObject {
    enum Screen { case onboarding, setupApps, permission, morning, idle, focus, close, classify, week }

    @Published var prefs = Prefs.load()
    @Published private(set) var session: FocusSession?
    @Published var showClose = false
    @Published var collapsed = false
    @Published var visible = true
    @Published var nudge: Nudge?
    @Published var extraGoalOpen = false
    @Published var editingGoals = false
    @Published var showWeek = false
    @Published private(set) var now = Date()
    @Published private var onboardingStep = 0
    @Published private var classifying = false
    @Published private var morningLaterDay: String?
    @Published private(set) var titlesAllowed = ContextReader.trusted
    @Published private(set) var ledger = TimeLedger.load(today: DayLogic.key())

    let day = DayStore()
    let engine = DriftEngine()
    let stats = StatsStore()
    let week = WeekHistory()
    var notifier: Notifier? {
        didSet { notifier?.onAskHeadphones = { [weak self] name in self?.askHeadphones(name) } }
    }
    var openPrefs: (() -> Void)?

    private var context = WorkContext(task: "", goals: [])
    private var lastSnapshot: ContextReader.Snapshot?
    private var lastMoment: Moment = .unknown
    private var otherGoalWatcher = GoalWatcher()
    private var forgotWatcher = GoalWatcher()
    private var shownMorning: String?
    private var shownClose: String?
    private var askedDevices = Set<String>()
    private var reportPrompted = UserDefaults.standard.string(forKey: "norte.reportPrompted")
    let toastSeconds: Double = 12

    private static let sessionKey = "norte.session"

    init() {
        engine.level = prefs.sensitivity
        Theme.setScale(prefs.textSizeValue)
        restoreSession()
        rebuildContext()
    }

    private func changed() { objectWillChange.send() }

    // MARK: leitura

    var screen: Screen {
        if !prefs.onboarded {
            return onboardingStep == 0 ? .onboarding : onboardingStep == 1 ? .setupApps : .permission
        }
        if classifying { return .classify }
        if showWeek { return .week }
        if showClose { return .close }
        if session != nil { return .focus }
        if DayLogic.needsMorning(day.plan, now: now), prefs.isWorkday(now), morningLaterDay != DayLogic.key(now) { return .morning }
        return .idle
    }

    var plan: DayPlan? { DayLogic.isToday(day.plan, now: now) ? day.plan : nil }
    var goals: [Goal] { plan?.goals ?? [] }
    var doneCount: Int { goals.filter(\.done).count }
    var allDone: Bool { goals.count >= Core.shared.day.maxGoals && goals.allSatisfy(\.done) }
    var snoozed: Bool { engine.isSnoozed(now: now) }
    var seeds: [String] { DayLogic.seedGoals(prev: day.plan, carry: day.carry) }
    var needsPlan: Bool { plan == nil }

    var carryText: String? {
        guard let n = day.carry?.nextStep, !n.isEmpty, DayLogic.needsMorning(day.plan, now: now) else { return nil }
        return n
    }

    var minutesLeft: Int {
        guard let s = session else { return 0 }
        return max(0, Int((s.endsAt.timeIntervalSince(now) / 60).rounded(.up)))
    }

    /// Fração que ainda falta (o anel encolhe).
    var progress: Double {
        guard let s = session else { return 0 }
        let total = s.endsAt.timeIntervalSince(s.startedAt)
        return total > 0 ? max(0, min(1, s.endsAt.timeIntervalSince(now) / total)) : 0
    }

    var clockText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "HH:mm · EEE d"
        return f.string(from: now)
    }

    /// Texto ao lado do ícone na barra de menu.
    var statusTitle: String { session != nil ? " \(minutesLeft) min" : "" }

    /// Os três tamanhos do Norte: tudo, uma linha, ou só a bússola e o tempo na barra de menu.
    enum Size { case large, small, hidden }
    var size: Size {
        get { !visible ? .hidden : collapsed ? .small : .large }
        set { visible = newValue != .hidden; collapsed = newValue == .small }
    }

    /// O dia de hoje em números.
    var todaySummary: DaySummary { week.lastWeek(now: now).last ?? DaySummary(date: DayLogic.key(now)) }

    // MARK: configuração inicial

    func saveName(_ name: String) {
        prefs.name = name.trimmingCharacters(in: .whitespaces)
        prefs.save()
        onboardingStep = 1
    }

    /// Das apps abertas, quais distraem.
    func saveSetupApps(_ classes: [String: AppClass]) {
        prefs.classes.merge(classes) { _, new in new }
        prefs.save()
        onboardingStep = 2
    }

    // MARK: dicas, no sítio onde se mexe

    enum Tip: String, CaseIterable {
        case goals, task, minutes, ring, hide
        var title: String {
            switch self {
            case .goals: return "Start here"
            case .task: return "Say what you are doing now"
            case .minutes: return "Choose how long"
            case .ring: return "These dots are your time"
            case .hide: return "You don't need to look at me"
            }
        }
        var text: String {
            switch self {
            case .goals: return "Write one thing you want to do today. One is enough. For example: Write the brief."
            case .task: return "Press one of today's goals, or write something else."
            case .minutes: return "Then press Start. If you are not sure, take the shortest one."
            case .ring: return "They go out one by one. When they are all out, I ask if it's done. If you drift before that, I ask one short question."
            case .hide: return "The minus makes me one line. The cross hides me: only the compass and the minutes stay at the top of the screen. Press the compass to bring me back."
            }
        }
    }

    /// A dica deste momento: a primeira que ainda não foi vista, no ecrã onde faz sentido.
    var tip: Tip? {
        guard let seen = prefs.tips else { return nil }
        let here: [Tip]
        switch screen {
        case .morning: here = [.goals]
        case .idle: here = [.task, .minutes]
        case .focus: here = [.ring, .hide]
        default: here = []
        }
        return here.first { !seen.contains($0.rawValue) }
    }

    func tipDone(_ t: Tip) {
        guard var seen = prefs.tips, !seen.contains(t.rawValue) else { return }
        seen.append(t.rawValue)
        prefs.tips = Tip.allCases.allSatisfy { seen.contains($0.rawValue) } ? nil : seen
        prefs.save()
    }

    func endTips() { prefs.tips = nil; prefs.save() }

    func showTips() {
        prefs.tips = []
        prefs.save()
        size = .large
    }

    /// Claro, escuro, ou como o Mac.
    func applyLook() {
        NSApp.appearance = prefs.look == "light" ? NSAppearance(named: .aqua) : prefs.look == "dark" ? NSAppearance(named: .darkAqua) : nil
    }

    /// Passo da permissão: ler o título da janela (para perceber o tema, não só a app).
    func allowTitles() {
        prefs.readTitles = true
        prefs.askedTitles = true
        ContextReader.requestTrust()
        finishOnboarding()
    }

    func skipTitles() {
        prefs.readTitles = false
        prefs.askedTitles = true
        finishOnboarding()
    }

    private func finishOnboarding() {
        prefs.onboarded = true
        prefs.tips = []      // começam as dicas
        prefs.save()
        onboardingStep = 0
    }

    func runningApps() -> [RunningApp] {
        var seen = Set<String>()
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil && $0.bundleIdentifier != Bundle.main.bundleIdentifier }
            .compactMap { a -> RunningApp? in
                guard let id = a.bundleIdentifier, seen.insert(id).inserted else { return nil }
                return RunningApp(id: id, name: a.localizedName ?? id)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func saveClasses(_ classes: [String: AppClass]) {
        prefs.classes.merge(classes) { _, new in new }
        prefs.save()
        classifying = false
    }

    func reclassify() {
        classifying = true
        visible = true
        collapsed = false
    }

    func cancelClassify() { classifying = false }

    func setPrefs(_ p: Prefs) {
        Theme.setScale(p.textSizeValue)
        prefs = p
        prefs.save()
        engine.level = p.sensitivity
        applyLook()
    }

    // MARK: Arranque

    func startDay(_ goals: [String]) {
        tipDone(.goals)
        let p = DayLogic.newPlan(goals, now: now)
        day.plan = p
        stats.record(.plan(goals: p.goals.count))
        rebuildContext()
        changed()
    }

    func skipDay() {
        day.plan = DayLogic.newPlan([], now: now)
        stats.record(.plan(goals: 0))
        rebuildContext()
        changed()
    }

    func morningLater() { morningLaterDay = DayLogic.key(now) }
    func planNow() { morningLaterDay = nil; visible = true; collapsed = false }

    // MARK: objetivos

    func toggleGoal(_ i: Int) {
        guard var p = plan, p.goals.indices.contains(i) else { return }
        p.goals[i].done.toggle()
        day.plan = p
        if p.goals[i].done {
            let all = p.goals.count >= Core.shared.day.maxGoals && p.goals.allSatisfy(\.done)
            let text = Phrases.say(all ? .allDone : .goalDone, name: prefs.name)
            notifier?.deliver(text, short: all ? "All done" : "Done", prefs: prefs, voice: all ? "allDone" : "goalDone")
        }
        changed()
    }

    func renameGoal(_ i: Int, _ text: String) {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard var p = plan, p.goals.indices.contains(i), !t.isEmpty else { return }
        p.goals[i].text = t
        day.plan = p
        rebuildContext()
        changed()
    }

    func deleteGoal(_ i: Int) {
        guard var p = plan, p.goals.indices.contains(i) else { return }
        p.goals.remove(at: i)
        day.plan = p
        rebuildContext()
        changed()
    }

    func addGoal(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        var p = plan ?? DayLogic.newPlan([], now: now)
        p.goals.append(Goal(text: t))
        day.plan = p
        extraGoalOpen = false
        rebuildContext()
        changed()
    }

    /// Ainda se pode juntar objetivos (até 3; a 4.ª só depois de acabar as 3).
    var canAddGoal: Bool {
        guard plan?.closed != true else { return false }
        return goals.count < Core.shared.day.maxGoals
    }

    // MARK: Foco

    func start(task: String, minutes: Int) {
        tipDone(.task); tipDone(.minutes)
        let t = Date()
        let s = FocusSession(task: task, minutes: minutes, startedAt: t, endsAt: t.addingTimeInterval(Double(minutes) * 60))
        session = s
        day.left = nil
        saveSession()
        engine.reset(now: t)
        otherGoalWatcher.reset()
        stats.record(.sessionStart(minutes: minutes))
        nudge = nil
        now = t
        rebuildContext()
    }

    func stop() {
        if session != nil { stats.record(.sessionStop) }
        endSession()
    }

    /// O que ficou a meio hoje, para continuar daí.
    var left: LeftOff? {
        guard let l = day.left, l.isOpen(plan, now: now) else { return nil }
        return l
    }

    func carryOn() {
        guard let l = left else { return }
        start(task: l.task, minutes: l.left >= 5 ? l.left : Core.shared.session.defaultMinutes)
    }

    private func endSession() {
        if let s = session {
            let t = Date()
            day.left = LeftOff(task: s.task, at: min(t, s.endsAt), left: max(0, Int(s.endsAt.timeIntervalSince(t) / 60)), date: DayLogic.key(t))
        }
        session = nil
        saveSession()
        rebuildContext()
    }

    func toggleSnooze() {
        if engine.isSnoozed() { engine.unsnooze() } else { engine.snooze(); stats.record(.snooze) }
        changed()
    }

    func toggleVoice() {
        prefs.voiceOn.toggle()
        prefs.save()
    }

    /// A sessão sobrevive a fechar a app ou reiniciar o Mac.
    private func saveSession() {
        if let s = session, let d = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(d, forKey: Self.sessionKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.sessionKey)
        }
    }

    private func restoreSession() {
        guard let d = UserDefaults.standard.data(forKey: Self.sessionKey),
              let s = try? JSONDecoder().decode(FocusSession.self, from: d) else { return }
        if s.endsAt > Date() {
            session = s
            engine.reset()
        } else {
            day.left = LeftOff(task: s.task, at: s.endsAt, left: 0, date: DayLogic.key(s.endsAt))
            UserDefaults.standard.removeObject(forKey: Self.sessionKey)
        }
    }

    // MARK: Fecho

    func openClose() {
        nudge = nil
        showClose = true
        visible = true
        collapsed = false
    }

    func closeDay(done: Set<Int>, open: String, next: String) {
        let (p, carry) = DayLogic.close(plan, done: done, open: open, nextStep: next, now: now)
        day.plan = p
        day.carry = carry
        endSession()
        day.left = nil
        showClose = false
        stats.record(.close(goalsDone: p.goals.filter(\.done).count, nextStep: !carry.nextStep.isEmpty))
        let text = carry.nextStep.isEmpty
            ? Phrases.say(.closedEmpty, name: prefs.name)
            : Phrases.say(.closed, name: prefs.name, task: carry.nextStep)
        notifier?.deliver(text, short: "Day closed", prefs: prefs, voice: "closed")
    }

    // MARK: avisos (cartão)

    func nudgeBack() {
        stats.record(.nudgeBack)
        nudge = nil
    }

    /// "Faz parte da tarefa": o Norte aprende este título e não volta a avisar por ele.
    func nudgeBelongs() {
        if let t = lastSnapshot?.title, !t.isEmpty { context.learn(t) }
        if let b = lastSnapshot?.bundleID, prefs.cls(for: b) == .distraction, lastSnapshot?.title.isEmpty != false {
            prefs.classes[b] = .depends     // sem título: a app deixa de contar como distração
            prefs.save()
        }
        stats.record(.nudgeBelongs)
        engine.forgive()
        nudge = nil
    }

    /// "It's done": se a tarefa era um objetivo de hoje, fica feito.
    func nudgeDone(_ task: String) {
        nudge = nil
        day.left = nil
        if let i = goals.firstIndex(where: { $0.text == task && !$0.done }) { toggleGoal(i) }
    }

    /// Mudar de tarefa não é falhar: termina a sessão e abre o widget para declarares a nova.
    func nudgeSwitched() {
        stats.record(.nudgeSwitched)
        nudge = nil
        endSession()
        visible = true
        collapsed = false
    }

    /// Estás a trabalhar noutro objetivo: passa a sessão para ele (mantém o tempo que falta).
    func switchSession(toGoal i: Int) {
        guard goals.indices.contains(i), let s = session else { nudge = nil; return }
        let left = max(5, Int(s.endsAt.timeIntervalSinceNow / 60))
        nudge = nil
        start(task: goals[i].text, minutes: left)
    }

    func startForgotten(goal i: Int) {
        guard goals.indices.contains(i) else { nudge = nil; return }
        start(task: goals[i].text, minutes: Core.shared.session.defaultMinutes)
    }

    func answerHeadphones(_ device: String, _ isHeadphones: Bool) {
        var map = prefs.btHeadphones ?? [:]
        map[device] = isHeadphones
        prefs.btHeadphones = map
        prefs.save()
        nudge = nil
    }

    private func askHeadphones(_ device: String) {
        guard !askedDevices.contains(device) else { return }
        askedDevices.insert(device)
        DispatchQueue.main.async {
            self.nudge = Nudge(kind: .askHeadphones(device), text: "\(device): headphones? I only speak if only you can hear.")
        }
    }

    private func show(_ kind: Nudge.Kind, _ text: String, short: String, voice: String?) {
        notifier?.deliver(text, short: short, prefs: prefs, voice: voice)
        nudge = Nudge(kind: kind, text: text)
    }

    // MARK: relatório

    func exportReport() {
        nudge = nil
        let prev = StatsStore.previousMonthKey()
        let month = stats.months[prev] != nil ? prev : StatsStore.monthKey()
        let settings = ["sensibilidade": String(prefs.sensitivity), "voz": prefs.speaks ? "on" : "off",
                        "fechoAs": String(prefs.closeHourValue), "titulos": prefs.readTitlesValue && titlesAllowed ? "on" : "off"]
        if stats.export(month: month, settings: settings) == nil {
            nudge = Nudge(kind: .info, text: "Couldn't save the report.")
        }
    }

    // MARK: contexto (título da janela)

    private func rebuildContext() {
        let anchors = context.task == (session?.task ?? "") ? context.anchors : []
        context = WorkContext(task: session?.task ?? "", goals: goals.map(\.text), anchors: anchors)
    }

    /// A cada 5 s: lê a janela da frente, classifica-a e soma o tempo do dia.
    func pollContext() {
        let trusted = ContextReader.trusted
        if trusted != titlesAllowed { titlesAllowed = trusted }
        guard prefs.onboarded, let snap = ContextReader.current(readTitle: prefs.readTitlesValue) else { return }
        let t = Date()
        let appClass = prefs.cls(for: snap.bundleID)
        let moment = context.classify(appClass: appClass, title: snap.title)
        let idle = Self.idleSeconds()

        // Tempo do dia (só se estás mesmo ao computador).
        let today = DayLogic.key(t)
        if ledger.date != today { ledger = TimeLedger(date: today) }
        if idle < 60, !goals.isEmpty || session != nil {
            ledger.add(goal: context.goalFor(title: snap.title), app: snap.appName, seconds: Core.shared.context.pollSeconds)
            ledger.save()
        }

        if snap != lastSnapshot {
            lastSnapshot = snap
            lastMoment = moment
            if let s = session {
                engine.appActivated(moment.engineClass, onTask: moment == .task, now: t)
                if let ev = engine.tick(idle: idle, front: moment.engineClass, now: t) { handle(ev, s) }
            }
        }

        if session != nil {
            if let g = otherGoalWatcher.watch(moment, now: t, after: Core.shared.context.otherGoalAfter), nudge == nil, goals.indices.contains(g) {
                show(.otherGoal(g), "Looks like you're on \"\(goals[g].text)\". Switch the session there?", short: "Another goal?", voice: nil)
            }
        } else if prefs.isWorkday(t), plan?.closed != true {
            if let g = forgotWatcher.watch(moment, now: t, after: Core.shared.context.forgotSessionAfter), nudge == nil, goals.indices.contains(g) {
                show(.forgotSession(g), "You're working on \"\(goals[g].text)\". Start counting?", short: "Start a session?", voice: nil)
            }
        }
    }

    // MARK: semana

    var weekReport: WeekReport { WeekReport(days: week.lastWeek(now: now)) }

    func openWeek() {
        week.record(ledger, goals: goals)
        nudge = nil
        showWeek = true
        visible = true
        collapsed = false
    }

    // MARK: sinais

    /// Sem permissão de títulos, a troca de app chega por aqui.
    func appActivated(_ bundleID: String?) {
        guard !(titlesAllowed && prefs.readTitlesValue) else { pollContext(); return }
        guard let s = session else { return }
        let m = context.classify(appClass: prefs.cls(for: bundleID), title: "")
        engine.appActivated(m.engineClass, onTask: false)
        if let ev = engine.tick(idle: Self.idleSeconds(), front: m.engineClass) { handle(ev, s) }
    }

    /// Chamado a cada 15 s.
    func tick() {
        now = Date()
        if ledger.date != DayLogic.key(now) { ledger = TimeLedger(date: DayLogic.key(now)); forgotWatcher.reset() }
        if let l = day.left, l.date != DayLogic.key(now) { day.left = nil }   // só serve no próprio dia
        week.record(ledger, goals: goals)
        dayCheck()
        guard let s = session else { return }
        if now >= s.endsAt {
            stats.record(.sessionEnd)
            endSession()
            show(.ended(s.task), Phrases.say(.end, name: prefs.name, task: s.task), short: "Session over", voice: "end")
            visible = true
            return
        }
        if let ev = engine.tick(idle: Self.idleSeconds(), front: lastMoment.engineClass) { handle(ev, s) }
    }

    /// Arranque, Fecho e relatório: um aviso discreto por dia, nunca uma janela a saltar.
    func dayCheck() {
        let today = DayLogic.key(now)
        if DayLogic.needsMorning(day.plan, now: now) {
            // Só em dia de trabalho, fora de sessão, e com alguém ao computador.
            guard prefs.isWorkday(now), session == nil, shownMorning != today, Self.idleSeconds() < 60 else { return }
            shownMorning = today
            let next = day.carry?.nextStep ?? ""
            let text = next.isEmpty
                ? Phrases.say(.morning, name: prefs.name)
                : Phrases.say(.morningCarry, name: prefs.name, task: next)
            notifier?.deliver(text, short: "Good morning ☀", prefs: prefs, voice: "morning")
            stats.record(.promptMorning)
            morningLaterDay = nil
            visible = true
            collapsed = false
        } else if session == nil, shownClose != today,
                  DayLogic.shouldPromptClose(day.plan, now: now, closeHour: prefs.closeHourValue) {
            shownClose = today
            stats.record(.promptClose)
            show(.closePrompt, Phrases.say(.closePrompt, name: prefs.name), short: "Close the day?", voice: "closePrompt")
        } else if session == nil, nudge == nil {
            let prev = StatsStore.previousMonthKey(now)
            if stats.months[prev] != nil, reportPrompted != prev {
                reportPrompted = prev
                UserDefaults.standard.set(prev, forKey: "norte.reportPrompted")
                nudge = Nudge(kind: .reportReady, text: "The monthly report is ready. Numbers only; it stays on this Mac until you export it.")
            }
        }
    }

    private func handle(_ ev: EngineEvent, _ s: FocusSession) {
        let n = prefs.name
        switch ev {
        case .switches, .distraction:
            stats.record(.nudge("drift"))
            week.nudge()
            show(.drift, Phrases.say(.drift, name: n, task: s.task), short: "Back to \(s.task)?", voice: "drift")
        case .stuck:
            stats.record(.nudge("stuck"))
            show(.stuck, Phrases.say(.stuck, name: n), short: "Here with you", voice: "stuck")
        case .pause:
            stats.record(.nudge("pause"))
            let mins = max(Int(Core.shared.timing.breakAfter / 60), engine.activeMinutes)
            show(.pause, Phrases.say(.pause, name: n, minutes: mins), short: "Break?", voice: "pause")
        }
    }

    static func idleSeconds() -> TimeInterval {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    }
}
