import SwiftUI

// Ecrãs do widget (desenho: canvas "Norte — painel e avisos v0.4").
// Largura fixa de 280 vezes o tamanho escolhido; a altura acompanha o conteúdo.

struct WidgetRoot: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Group {
            if m.collapsed && ![NorteModel.Screen.onboarding, .setupApps, .permission, .classify].contains(m.screen) {
                VStack(alignment: .trailing, spacing: 0) {
                    if let n = m.nudge {
                        SmallNudge(n: n).id(n.id)
                            .padding(.horizontal, 12).padding(.vertical, 8).frame(width: Theme.s(300))
                            .background(RoundedRectangle(cornerRadius: 18).fill(Theme.surface))
                            .foregroundColor(Theme.ink)
                    }
                    PillView()
                }
            } else {
                VStack(spacing: 0) {   // duas peças encostadas: os cantos entram para dentro onde se tocam
                    Card { screen }
                    if let n = m.nudge { NudgeStrip(n: n).id(n.id) }
                }
            }
        }
        .fixedSize()
        .id(m.prefs.textSizeValue)   // mudar o tamanho redesenha tudo
    }

    @ViewBuilder private var screen: some View {
        switch m.screen {
        case .onboarding: OnboardingName()
        case .setupApps: SetupApps()
        case .permission: PermissionView()
        case .classify: OnboardingApps()
        case .morning: MorningView()
        case .idle: IdleView()
        case .focus: FocusView()
        case .close: CloseView()
        case .week: WeekView()
        }
    }
}

struct Card<Content: View>: View {
    let content: Content
    var width: CGFloat = 280
    init(width: CGFloat = 280, @ViewBuilder _ content: () -> Content) { self.width = width; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(width: Theme.s(width), alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.surface))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
            .foregroundColor(Theme.ink)
    }
}

struct Header: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        HStack(spacing: 2) {
            Text(m.clockText).font(Theme.mono(11)).foregroundColor(Theme.muted)
            Spacer()
            IconButton(symbol: "minus", label: "Minimise") { m.collapsed = true }
            IconButton(symbol: "xmark", label: "Hide (bring it back from ◎ in the menu bar)") { m.visible = false }
        }
    }
}

struct Footer: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        HStack(spacing: 2) {
            if let p = m.plan, !p.closed {
                Button("Close the day") { m.openClose() }
                    .buttonStyle(.plain).font(Theme.body(12)).foregroundColor(Theme.ink)
            } else if m.plan?.closed == true {
                Text("Day closed").muted()
            }
            Spacer()
            if m.prefs.readTitlesValue && !m.titlesAllowed {
                IconButton(symbol: "eye.slash", label: "Norte can't read window titles. Open Settings → Accessibility") {
                    ContextReader.openAccessibilitySettings()
                }
            }
            if Prefs.voiceReady {
                IconButton(symbol: "headphones",
                           label: m.prefs.voiceOn ? "Audio nudges: on" : "Audio nudges: off",
                           active: m.prefs.voiceOn) { m.toggleVoice() }
            }
            IconButton(symbol: "chart.bar", label: "Your week") { m.openWeek() }
            IconButton(symbol: "gearshape", label: "Settings") { m.openPrefs?() }
        }
    }
}

// MARK: - Configuração inicial

struct OnboardingName: View {
    @EnvironmentObject var m: NorteModel
    @State private var name = ""
    var body: some View {
        Eyebrow("Setting up · 1 of 3", color: Theme.focusText)
        Text("Hi. What should I call you?").font(Theme.display(20)).fixedSize(horizontal: false, vertical: true)
        Text("Norte uses your name in what it says to you. Everything stays on this Mac.")
            .muted().fixedSize(horizontal: false, vertical: true)
        Field(placeholder: "e.g. Sam", text: $name) { m.saveName(name) }
        Button { m.saveName(name) } label: { Text("Continue") }.norte(.primary)
        Button("Skip") { m.saveName("") }.norte(.quiet)
    }
}

/// Segundo passo: das apps abertas, quais distraem. O resto fica com o palpite do Norte.
struct SetupApps: View {
    @EnvironmentObject var m: NorteModel
    @State private var apps: [RunningApp] = []
    @State private var pulls: Set<String> = []

    var body: some View {
        Eyebrow("Setting up · 2 of 3", color: Theme.focusText)
        Text("Which of these pull you away?").font(Theme.display(18)).fixedSize(horizontal: false, vertical: true)
        Text("These are the apps open now. If you stay in one of them for a while, I ask one short question.")
            .muted().fixedSize(horizontal: false, vertical: true)
        ScrollView {
            VStack(spacing: 0) {
                ForEach(apps) { a in
                    Toggle(isOn: Binding(get: { pulls.contains(a.id) }, set: { if $0 { pulls.insert(a.id) } else { pulls.remove(a.id) } })) {
                        Text(a.name).font(Theme.body(13)).lineLimit(1)
                    }
                    .toggleStyle(NorteSwitch())
                    .padding(.vertical, Theme.s(5))
                }
            }
        }
        .frame(height: min(Theme.s(230), CGFloat(max(apps.count, 1)) * Theme.s(36)))
        Button { save() } label: { Text("Continue") }.norte(.primary)
            .onAppear {
                apps = m.runningApps()
                pulls = Set(apps.map(\.id).filter { m.prefs.cls(for: $0) == .distraction })
            }
    }

    private func save() {
        var out: [String: AppClass] = [:]
        for a in apps {
            let was = m.prefs.cls(for: a.id)
            out[a.id] = pulls.contains(a.id) ? .distraction : was == .distraction ? .depends : was
        }
        m.saveSetupApps(out)
    }
}

/// Uma dica, encostada ao sítio onde se mexe. Só uma de cada vez, e só enquanto a pessoa faz a coisa a sério.
struct TipBubble: View {
    @EnvironmentObject var m: NorteModel
    let tip: NorteModel.Tip
    var arrow: HorizontalAlignment = .leading
    var example: (() -> Void)? = nil

    var body: some View {
        if m.tip == tip {
            VStack(alignment: arrow, spacing: 0) {
                TipArrow().fill(Theme.brand).frame(width: Theme.s(18), height: Theme.s(9)).padding(.horizontal, Theme.s(18))
                VStack(alignment: .leading, spacing: 8) {
                    Text(tip.title).font(Theme.body(14, .bold)).fixedSize(horizontal: false, vertical: true)
                    Text(tip.text).font(Theme.body(13)).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 0) {
                        if let example { Button("Use an example") { example() }.buttonStyle(TipButton()) }
                        Button("Got it") { m.tipDone(tip) }.buttonStyle(TipButton())
                    }
                    Button("No more tips") { m.endTips() }
                        .buttonStyle(.plain).font(Theme.body(12)).underline()
                }
                .padding(Theme.s(12))
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14).fill(Theme.brand))
            }
            .foregroundColor(Theme.onBrand)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Tip")
        }
    }
}

private struct TipArrow: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.maxY + 1))
            p.addLine(to: CGPoint(x: r.midX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY + 1))
            p.closeSubpath()
        }
    }
}

private struct TipButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.body(13, .semibold))
            .foregroundColor(Theme.brand)
            .frame(maxWidth: .infinity, minHeight: Theme.s(32))
            .background(RoundedRectangle(cornerRadius: 11).fill(Theme.onBrand).opacity(configuration.isPressed ? 0.8 : 1))
            .contentShape(Rectangle())
    }
}

extension AppClass {
    var short: String {
        switch self {
        case .work: return "Work"
        case .distraction: return "Distracts"
        case .depends: return "Depends"
        }
    }
}

struct OnboardingApps: View {
    @EnvironmentObject var m: NorteModel
    @State private var apps: [RunningApp] = []
    @State private var classes: [String: AppClass] = [:]

    var body: some View {
        Eyebrow("Classify apps", color: Theme.focusText)
        Text("What's work and what's a distraction?").font(Theme.display(18)).fixedSize(horizontal: false, vertical: true)
        Text("Only for apps without a useful title. With title reading on, Norte works out the topic by itself; this is just a starting point.")
            .muted().fixedSize(horizontal: false, vertical: true)
        ScrollView {
            VStack(spacing: 6) {
                ForEach(apps) { a in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(a.name).font(Theme.body(12, .semibold)).lineLimit(1)
                        Choice(a.name, AppClass.allCases.map { .init($0, $0.short) }, binding(a.id))
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .frame(height: min(Theme.s(300), CGFloat(max(apps.count, 1)) * Theme.s(62)))
        Button { m.saveClasses(classes) } label: { Text("Save") }.norte(.primary)
        Button("Cancel") { m.cancelClassify() }.norte(.quiet)
            .onAppear {
                apps = m.runningApps()
                classes = Dictionary(apps.map { ($0.id, m.prefs.cls(for: $0.id)) }, uniquingKeysWith: { a, _ in a })
            }
    }

    private func binding(_ id: String) -> Binding<AppClass> {
        Binding(get: { classes[id] ?? .depends }, set: { classes[id] = $0 })
    }
}

// MARK: - Arranque

struct MorningView: View {
    @EnvironmentObject var m: NorteModel
    @State private var goals = Array(repeating: "", count: Core.shared.day.maxGoals)
    @State private var seeded = false

    var body: some View {
        Header()
        Text(m.prefs.name.isEmpty ? "Good morning." : "Good morning, \(m.prefs.name).").font(Theme.display(22))
        if let c = m.carryText {
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow("Yesterday you left", color: Theme.focusText)
                Text(c).font(Theme.body(13, .semibold)).fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.focusDeep))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.focus.opacity(0.35)))
        }
        Text("What would make today a good day?").muted(13)
        VStack(spacing: 6) {
            ForEach(goals.indices, id: \.self) { i in
                HStack(spacing: 8) {
                    Text(String(format: "%02d", i + 1)).font(Theme.mono(12))
                        .foregroundColor(i == 0 ? Theme.focusText : Theme.muted).frame(width: Theme.s(20), alignment: .leading)
                    Field(placeholder: i == 0 ? "Goal 1" : "Optional", text: $goals[i])
                }
                if i == 0 { TipBubble(tip: .goals) { goals[0] = "Write the brief" } }
            }
        }
        Text("The order is the priority. Only three, on purpose.").muted(11)
        CutButton(symbol: .arrow, title: "Start the day") { m.startDay(goals) }
        HStack(spacing: 0) {
            Button("Skip today") { m.skipDay() }.norte(.quiet)
            Button("Not now") { m.morningLater() }.norte(.quiet)
                .onAppear {
                    guard !seeded else { return }
                    for (i, s) in m.seeds.prefix(goals.count).enumerated() { goals[i] = s }
                    seeded = true
                }
        }
    }
}

// MARK: - Permissão (ler o título da janela)

struct PermissionView: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Eyebrow("Setting up · 3 of 3", color: Theme.focusText)
        Text("Can I read the title of the front window?").font(Theme.display(18)).fixedSize(horizontal: false, vertical: true)
        Text("That way I understand the topic, not just the app. E.g. \"NeuroBuddy Benchmarking – Claude\" in the browser counts as work on the right task, and YouTube doesn't.")
            .muted().fixedSize(horizontal: false, vertical: true)
        VStack(alignment: .leading, spacing: 6) {
            Label("The title is read in the moment and forgotten", systemImage: "checkmark")
            Label("At the end of the day, only minutes per goal remain", systemImage: "checkmark")
            Label("Nothing leaves this Mac", systemImage: "checkmark")
        }
        .font(Theme.body(12))
        .foregroundColor(Theme.soft)
        Text("macOS will open Settings → Privacy → Accessibility. Turn Norte on in the list.")
            .muted(11).fixedSize(horizontal: false, vertical: true)
        Button { m.allowTitles() } label: { Text("Allow") }.norte(.primary)
        Button("Not now (I'll only see the app)") { m.skipTitles() }.norte(.quiet)
    }
}

// MARK: - Objetivos

struct GoalRow: View {
    let goal: Goal
    let toggle: () -> Void
    var pick: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 10) {
            Button(action: toggle) {
                Image(systemName: goal.done ? "checkmark.square.fill" : "square")
                    .font(.system(size: Theme.s(15)))
                    .foregroundColor(goal.done ? Theme.focus : Theme.muted)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(goal.done ? "Mark \(goal.text) as not done" : "Mark \(goal.text) as done")
            Text(goal.text)
                .font(Theme.body(13))
                .strikethrough(goal.done)
                .foregroundColor(goal.done ? Theme.muted : Theme.ink)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture { pick?() }
        }
        .frame(minHeight: Theme.s(30))
    }
}

/// Linha em modo de edição: renomear ou apagar.
struct GoalEditRow: View {
    @EnvironmentObject var m: NorteModel
    let index: Int
    @State private var text = ""
    var body: some View {
        HStack(spacing: 6) {
            Field(placeholder: "Goal", text: $text) { m.renameGoal(index, text) }
                .onAppear { if m.goals.indices.contains(index) { text = m.goals[index].text } }
            IconButton(symbol: "trash", label: "Delete goal") { m.deleteGoal(index) }
        }
    }
}

struct GoalsList: View {
    @EnvironmentObject var m: NorteModel
    var onPick: ((String) -> Void)? = nil
    @State private var newGoal = ""

    var body: some View {
        if !m.goals.isEmpty || (m.editingGoals && m.canAddGoal) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Eyebrow(m.allDone ? "Today · \(m.doneCount) of \(m.goals.count)" : "Today",
                            color: m.allDone ? Theme.focusText : Theme.muted)
                    Spacer()
                    if !m.editingGoals { Segments(total: m.goals.count, done: m.doneCount) }
                    IconButton(symbol: m.editingGoals ? "checkmark" : "pencil",
                               label: m.editingGoals ? "Done editing" : "Edit goals",
                               active: m.editingGoals) {
                        if m.editingGoals { m.editingGoals = false } else { m.editingGoals = true }
                    }
                }
                .padding(.bottom, 4)
                if m.editingGoals {
                    VStack(spacing: 6) {
                        ForEach(m.goals.indices, id: \.self) { i in GoalEditRow(index: i).id("\(i)-\(m.goals[i].text)") }
                        if m.canAddGoal {
                            Field(placeholder: "Add goal", text: $newGoal) { m.addGoal(newGoal); newGoal = "" }
                        }
                    }
                    Text("Enter saves each line.").muted(11).padding(.top, 2)
                } else {
                    ForEach(m.goals.indices, id: \.self) { i in
                        let g = m.goals[i]
                        GoalRow(goal: g, toggle: { m.toggleGoal(i) },
                                pick: (onPick == nil || g.done) ? nil : { onPick?(g.text) })
                    }
                    if m.goals.count >= Core.shared.day.maxGoals && !m.allDone {
                        HStack(spacing: 6) {
                            Image(systemName: "lock").font(.system(size: Theme.s(10)))
                            Text("A 4th opens after these three").font(Theme.body(11))
                        }
                        .foregroundColor(Theme.muted)
                        .padding(.top, 2)
                    }
                }
            }
        }
    }
}

struct DoneCard: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("You did what you said you'd do.").font(Theme.display(16)).fixedSize(horizontal: false, vertical: true)
            Text("All three are done. One more, or close here?").font(Theme.body(12)).foregroundColor(Theme.soft)
            CutButton(symbol: .check, title: "Close the day") { m.openClose() }
            Button("One more (opens a 4th)") { m.extraGoalOpen = true }.norte(.ghost)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.focusDeep))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.focus.opacity(0.35)))
    }
}

// MARK: - Entre sessões

struct IdleView: View {
    @EnvironmentObject var m: NorteModel
    @State private var task = ""
    @State private var minutes = Core.shared.session.defaultMinutes
    @State private var extra = ""

    var body: some View {
        Header()
        LeftCard()
        if m.needsPlan && !m.editingGoals {
            HStack(spacing: 8) {
                Text(m.prefs.isWorkday(m.now) ? "No goals for today yet." : "Day off. No goals.")
                    .muted().frame(maxWidth: .infinity, alignment: .leading)
                Button("Plan") { m.planNow() }.buttonStyle(ChipStyle(selected: false)).frame(width: Theme.s(80))
            }
        }
        if m.allDone && !m.extraGoalOpen && m.plan?.closed != true && m.goals.count == Core.shared.day.maxGoals {
            DoneCard()
        }
        GoalsList { task = $0 }
        if m.extraGoalOpen {
            Field(placeholder: "Today's 4th (and last)", text: $extra) { m.addGoal(extra); extra = "" }
        }
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("What are you going to do?")
            Field(placeholder: m.goals.isEmpty ? "e.g. review screen 3" : "Pick a goal above or type one", text: $task) { start() }
            TipBubble(tip: .task) { task = m.goals.first { !$0.done }?.text ?? "Write the brief" }
            Choice("How long", Core.shared.session.minutes.map { .init($0, "\($0) min") }, $minutes)
            TipBubble(tip: .minutes)
        }
        CutButton(symbol: .mark, title: "Start") { start() }
            .disabled(task.trimmingCharacters(in: .whitespaces).isEmpty)
        Footer()
    }

    private func start() {
        let t = task.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        m.start(task: t, minutes: minutes)
        task = ""
    }
}

/// Onde a pessoa ia, e um botão para continuar daí.
struct LeftCard: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        if let l = m.left {
            VStack(alignment: .leading, spacing: 6) {
                Text("You were on").font(Theme.body(13))
                Text(l.task).font(Theme.display(17)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                Text(when(l)).muted().fixedSize(horizontal: false, vertical: true)
                CutButton(symbol: .arrow, title: "Carry on", soft: true) { m.carryOn() }.padding(.top, 4)
            }
            .padding(Theme.s(12))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.surface2))
        }
    }
    private func when(_ l: LeftOff) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "HH:mm"
        return "You stopped at \(f.string(from: l.at))" + (l.left > 0 ? ", with \(l.left) min left." : ".")
    }
}

// MARK: - Foco

struct FocusView: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Header()
        TipBubble(tip: .hide, arrow: .trailing)
        if let s = m.session {
            VStack(spacing: 8) {
                ZStack {
                    Ring(progress: m.progress, size: Theme.s(148), line: Theme.s(7))
                    VStack(spacing: 9) {
                        DotNumber(text: "\(m.minutesLeft)", cell: 6.4 * Theme.scale)
                        Text("min left").font(Theme.body(12, .semibold))
                    }
                }
                .background(DotWaves())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(m.minutesLeft) of \(s.minutes) minutes left")
                Text(s.task).font(Theme.display(20)).multilineTextAlignment(.center)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true).padding(.top, 6)
                Text("\(s.minutes) min session").muted()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .clipped()
            TipBubble(tip: .ring, arrow: .center)
            HStack(spacing: 0) {
                CutButton(symbol: .mute, title: m.snoozed ? "Snoozed" : "Snooze", soft: true, leading: true) { m.toggleSnooze() }
                CutButton(symbol: .stop, title: "End session", soft: true) { m.stop() }
            }
            TodayNumbers()
        }
        Rectangle().fill(Theme.line).frame(height: 1)
        GoalsList()
        Footer()
    }
}

/// Hoje, em números simples. Sem percentagens nem comparação.
struct TodayNumbers: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        let d = m.todaySummary
        HStack(spacing: 0) {
            WeekStat(value: "\(d.goalMinutes)", label: "min on goals")
            if !m.goals.isEmpty { WeekStat(value: "\(m.doneCount)/\(m.goals.count)", label: "goals done") }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Today so far")
    }
}

// MARK: - Fecho

struct TimeSummary: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        let L = m.ledger
        let others = L.topOthers
        if !L.goals.isEmpty || !others.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Eyebrow("Where the time went")
                    Spacer()
                    Text("\(L.onGoalsPct)% on goals").font(Theme.mono(10)).foregroundColor(Theme.focusText)
                }
                ForEach(m.goals.indices, id: \.self) { i in
                    TimeBar(label: m.goals[i].text, minutes: L.minutes(goal: i), color: Theme.focus, max: maxMinutes)
                }
                ForEach(others.indices, id: \.self) { i in
                    TimeBar(label: others[i].app, minutes: others[i].minutes, color: Theme.other, max: maxMinutes)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.surface2))
        }
    }

    private var maxMinutes: Int {
        let g = m.goals.indices.map { m.ledger.minutes(goal: $0) }
        let o = m.ledger.topOthers.map(\.minutes)
        return max(1, (g + o).max() ?? 1)
    }
}

struct TimeBar: View {
    let label: String
    let minutes: Int
    let color: Color
    let max: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(Theme.body(11)).lineLimit(1)
                Spacer()
                Text(minutes >= 60 ? "\(minutes / 60)h\(String(format: "%02d", minutes % 60))" : "\(minutes)m")
                    .font(Theme.mono(10)).foregroundColor(Theme.muted)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.track)
                    Capsule().fill(color).frame(width: g.size.width * CGFloat(minutes) / CGFloat(Swift.max(max, 1)))
                }
            }
            .frame(height: 4)
        }
    }
}

struct CloseView: View {
    @EnvironmentObject var m: NorteModel
    @State private var done: Set<Int> = []
    @State private var open = ""
    @State private var next = ""

    var body: some View {
        Header()
        Text("Close the day").font(Theme.display(20))
        Text("Leave the context ready for tomorrow.").muted()
        TimeSummary()
        Eyebrow("What got done?")
        if m.goals.isEmpty {
            Text("No goals today.").muted(13)
        } else {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(m.goals.indices, id: \.self) { i in
                    let g = m.goals[i]
                    GoalRow(goal: Goal(text: g.text, done: g.done || done.contains(i)), toggle: {
                        if done.contains(i) { done.remove(i) } else { done.insert(i) }
                    })
                }
            }
        }
        // Group: o ViewBuilder só aceita 10 vistas seguidas antes do macOS 14.
        Group {
            Eyebrow("What's still open?")
            Field(placeholder: "optional", text: $open)
            Eyebrow("Tomorrow's first step", color: Theme.focusText)
            Field(placeholder: "e.g. open file X and review screen 3", text: $next) { submit() }
        }
        CutButton(symbol: .check, title: "Close the day") { submit() }
        Button("Not now") { m.showClose = false }.norte(.quiet)
    }

    private func submit() { m.closeDay(done: done, open: open, next: next) }
}

// MARK: - Minimizado

struct PillView: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Button { m.collapsed = false } label: {
            HStack(spacing: 10) {
                if m.session != nil {
                    Ring(progress: m.progress, size: Theme.s(30), line: Theme.s(3.5))
                } else {
                    NorteMark(size: Theme.s(24))
                }
                Text(m.session?.task ?? (m.goals.isEmpty ? "Norte" : "\(m.doneCount) of \(m.goals.count) done"))
                    .font(Theme.body(13, .semibold)).lineLimit(1)
                    .frame(maxWidth: Theme.s(170), alignment: .leading)
                if m.session != nil {
                    Text("\(m.minutesLeft)m").font(Theme.mono(12)).foregroundColor(Theme.muted)
                }
                if !m.goals.isEmpty {
                    HStack(spacing: 2) {
                        ForEach(m.goals.indices, id: \.self) { i in
                            Circle().fill(m.goals[i].done ? Theme.focus : Theme.dotOff).frame(width: 6, height: 6)
                        }
                    }
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 16)
            .frame(height: Theme.s(48))
            .background(Capsule().fill(Theme.surface))
            .overlay(Capsule().stroke(Theme.line))
            .foregroundColor(Theme.ink)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Norte")
    }
}

// MARK: - Cartão de aviso

struct ToastRoot: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Group {
            if let n = m.nudge { ToastView(n: n).id(n.id) } else { Color.clear.frame(width: 1, height: 1) }
        }
        .fixedSize()
    }
}

/// Com o Norte escondido: um aviso pequeno, logo abaixo da barra de menu, por baixo da bússola e do tempo.
struct ToastView: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    @State private var down = false
    let n: Nudge

    var body: some View {
        SmallNudge(n: n)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(width: Theme.s(300))
            .background(RoundedRectangle(cornerRadius: 18).fill(Theme.surface))
            .foregroundColor(Theme.ink)
            .padding(.top, 8)   // um espacinho entre a barra e o aviso
            .offset(y: down || calm ? 0 : -Theme.s(140))   // desce da barra, uma vez
            .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { down = true } }
    }
}

/// O aviso curto: a pergunta e duas ações, voltar à tarefa ou abrir o Norte grande.
struct SmallNudge: View {
    @EnvironmentObject var m: NorteModel
    let n: Nudge
    var body: some View {
        HStack(spacing: 6) {
            Text(n.text).font(Theme.body(13, .semibold)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if n.kind == .drift {
                IconButton(symbol: "checkmark", label: "Going back") { m.nudgeBack() }
            } else {
                IconButton(symbol: "xmark", label: "Dismiss nudge") { m.nudge = nil }
            }
            IconButton(symbol: "chevron.down", label: "Open Norte") { m.size = .large }
        }
        .leavesAlone(n, m)
    }
}

extension View {
    /// O aviso desaparece sozinho, exceto os que esperam resposta.
    func leavesAlone(_ n: Nudge, _ m: NorteModel) -> some View {
        task(id: n.id) {
            guard !n.sticky else { return }
            try? await Task.sleep(nanoseconds: UInt64(m.toastSeconds * 1_000_000_000))
            if m.nudge?.id == n.id { m.nudge = nil }
        }
    }
}

/// O aviso do painel grande: outra peça, encostada por baixo, com todas as respostas.
struct NudgeStrip: View {
    @EnvironmentObject var m: NorteModel
    let n: Nudge
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 2) {
                Text(n.text).font(Theme.body(14, .semibold)).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if Prefs.voiceReady {
                    IconButton(symbol: m.prefs.voiceOn ? "headphones" : "text.alignleft",
                               label: m.prefs.voiceOn ? "Audio nudges (on). Switch to text only" : "Text-only nudges. Switch to audio",
                               active: m.prefs.voiceOn) { m.toggleVoice() }
                }
                IconButton(symbol: "xmark", label: "Dismiss nudge") { m.nudge = nil }
            }
            if n.asks { NudgeActions(n: n) }
        }
        .padding(14)
        .frame(width: Theme.s(280), alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.track))
        .foregroundColor(Theme.ink)
        .leavesAlone(n, m)
    }
}

/// As respostas de cada aviso.
struct NudgeActions: View {
    @EnvironmentObject var m: NorteModel
    let n: Nudge
    @ViewBuilder var body: some View {
        switch n.kind {
        case .drift:
            VStack(spacing: 0) {
                CutButton(symbol: .arrow, title: "Going back") { m.nudgeBack() }
                HStack(spacing: 0) {
                    Button("It's part of it") { m.nudgeBelongs() }.norte(.soft)
                        .help("This is part of the task: Norte learns and won't nudge you for this again")
                    Button("Switched") { m.nudgeSwitched() }.norte(.soft)
                        .help("I switched tasks: ends the session")
                }
            }
        case .otherGoal(let g):
            HStack(spacing: 0) {
                Button("Switch there") { m.switchSession(toGoal: g) }.norte(.solid)
                Button("I'll continue") { m.nudge = nil }.norte(.soft)
            }
        case .forgotSession(let g):
            HStack(spacing: 0) {
                Button("Start \(Core.shared.session.defaultMinutes)m") { m.startForgotten(goal: g) }.norte(.solid)
                Button("Not now") { m.nudge = nil }.norte(.soft)
            }
        case .ended(let task):
            HStack(spacing: 0) {
                Button("It's done") { m.nudgeDone(task) }.norte(.solid)
                Button("Not yet") { m.nudge = nil }.norte(.soft)
            }
        case .askHeadphones(let device):
            HStack(spacing: 0) {
                Button("Headphones") { m.answerHeadphones(device, true) }.norte(.solid)
                Button("Speaker") { m.answerHeadphones(device, false) }.norte(.soft)
            }
        case .closePrompt:
            HStack(spacing: 0) {
                Button("Close the day") { m.openClose() }.norte(.solid)
                Button("Not now") { m.nudge = nil }.norte(.soft)
            }
        case .reportReady:
            HStack(spacing: 0) {
                Button("Export report") { m.exportReport() }.norte(.solid)
                Button("Later") { m.nudge = nil }.norte(.soft)
            }
        default:
            EmptyView()
        }
    }
}

// MARK: - Semana

struct WeekView: View {
    @EnvironmentObject var m: NorteModel

    var body: some View {
        let r = m.weekReport
        HStack {
            Eyebrow("Last 7 days", color: Theme.focusText)
            Spacer()
            IconButton(symbol: "xmark", label: "Close the week") { m.showWeek = false }
        }
        Text("Your week").font(Theme.display(20))
        if r.isEmpty {
            Text("No data yet. Norte starts counting when you plan the day or start a session.")
                .muted().fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(spacing: 0) {   // peças encaixadas
                WeekStat(value: hm(r.goalMinutes), label: "on goals")
                WeekStat(value: r.goalsTotal > 0 ? "\(min(100, 100 * r.goalsDone / r.goalsTotal))%" : "0", label: "of \(r.goalsTotal) goals done")
                WeekStat(value: "\(r.nudges)", label: "nudges")
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Eyebrow("Per day")
                    Spacer()
                    Text("\(r.onGoalsPct)% on goals").font(Theme.mono(10)).foregroundColor(Theme.focusText)
                }
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(r.days.indices, id: \.self) { i in
                        DayColumn(day: r.days[i], unit: dotMinutes(r))
                    }
                }
                .frame(height: Theme.s(122))
                HStack(spacing: 12) {
                    Legend(color: Theme.focus, text: "goals")
                    Legend(color: Theme.other, text: "off goals")
                    Spacer()
                    Text("1 dot = \(dotMinutes(r)) min").muted(11)
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.surface2))

            if !r.topApps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("Off goals")
                    let top = r.topApps
                    ForEach(top.indices, id: \.self) { i in
                        TimeBar(label: top[i].app, minutes: top[i].minutes, color: Theme.other, max: top.first?.minutes ?? 1)
                    }
                }
            }
            if let h = r.peakHour {
                Text("You drift most around \(h):00. Try putting a short task there.")
                    .font(Theme.body(12)).foregroundColor(Theme.soft).fixedSize(horizontal: false, vertical: true)
            }
        }
        Text("Only minutes per app and per goal, on this Mac. Never titles. Kept for 14 days.")
            .muted(11).fixedSize(horizontal: false, vertical: true)
    }

    /// Quantos minutos vale um ponto, para o dia mais cheio caber em 8.
    private func dotMinutes(_ r: WeekReport) -> Int { [15, 30, 60, 90, 120, 180].first { maxDay(r) <= $0 * 8 } ?? 240 }
    private func maxDay(_ r: WeekReport) -> Int { max(1, r.days.map { $0.goalMinutes + $0.otherMinutes }.max() ?? 1) }

    private func hm(_ minutes: Int) -> String {
        minutes >= 60 ? "\(minutes / 60)h\(String(format: "%02d", minutes % 60))" : "\(minutes)m"
    }
}

struct WeekStat: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            DotNumber(text: value, cell: 2.4 * Theme.scale)
            Text(label).font(Theme.body(11)).foregroundColor(Theme.muted)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.surface2))
    }
}

/// Um dia em pontos, de baixo para cima: primeiro os objetivos, depois o resto.
struct DayColumn: View {
    let day: DaySummary
    let unit: Int
    private static let letters = ["S", "M", "T", "W", "T", "F", "S"]

    var body: some View {
        VStack(spacing: 3) {
            Spacer(minLength: 0)
            ForEach(0..<count(day.otherMinutes), id: \.self) { _ in dot(Theme.other) }
            ForEach(0..<count(day.goalMinutes), id: \.self) { _ in dot(Theme.focus) }
            if day.goalMinutes + day.otherMinutes == 0 { dot(Theme.dotOff) }
            Text(letter).font(Theme.body(11)).foregroundColor(Theme.muted).padding(.top, 3)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.date): \(day.goalMinutes) minutes on goals, \(day.otherMinutes) off")
    }

    private func dot(_ color: Color) -> some View { Circle().fill(color).frame(width: 8, height: 8) }
    /// Arredonda, mas algum tempo nunca aparece como zero.
    private func count(_ minutes: Int) -> Int {
        minutes == 0 ? 0 : max(1, Int((Double(minutes) / Double(unit)).rounded()))
    }

    private var letter: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: day.date) else { return "·" }
        return Self.letters[Calendar.current.component(.weekday, from: d) - 1]
    }
}

struct Legend: View {
    let color: Color
    let text: String
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(Theme.body(11)).foregroundColor(Theme.muted)
        }
    }
}
