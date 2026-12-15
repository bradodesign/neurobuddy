import SwiftUI

// Ecrãs do widget (desenho: canvas "Norte — painel e avisos v0.4").
// Largura fixa de 280; a altura acompanha o conteúdo.

struct WidgetRoot: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Group {
            if m.collapsed && ![NorteModel.Screen.onboarding, .permission, .classify].contains(m.screen) {
                PillView()
            } else {
                Card { screen }
            }
        }
        .fixedSize()
        .preferredColorScheme(.dark)
    }

    @ViewBuilder private var screen: some View {
        switch m.screen {
        case .onboarding: OnboardingName()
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
            .frame(width: width, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.surface))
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
            IconButton(symbol: "minus", label: "Minimizar") { m.collapsed = true }
            IconButton(symbol: "xmark", label: "Esconder (volta pelo ◎ na barra de menu)") { m.visible = false }
        }
    }
}

struct Footer: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        HStack(spacing: 2) {
            if let p = m.plan, !p.closed {
                Button("Fechar o dia") { m.openClose() }
                    .buttonStyle(.plain).font(Theme.body(12)).foregroundColor(Theme.ink)
            } else if m.plan?.closed == true {
                Text("Dia fechado").muted()
            }
            Spacer()
            if m.prefs.readTitlesValue && !m.titlesAllowed {
                IconButton(symbol: "eye.slash", label: "O Norte não consegue ler o título das janelas. Abrir Definições → Acessibilidade") {
                    ContextReader.openAccessibilitySettings()
                }
            }
            IconButton(symbol: "headphones",
                       label: m.prefs.voiceOn ? "Avisos em áudio: ligado" : "Avisos em áudio: desligado",
                       active: m.prefs.voiceOn) { m.toggleVoice() }
            IconButton(symbol: "chart.bar", label: "A tua semana") { m.openWeek() }
            IconButton(symbol: "gearshape", label: "Preferências") { m.openPrefs?() }
        }
    }
}

// MARK: - Configuração inicial

struct OnboardingName: View {
    @EnvironmentObject var m: NorteModel
    @State private var name = ""
    var body: some View {
        Eyebrow("Norte · UX Messy", color: Theme.focusText)
        Text("Olá. Como queres que te trate?").font(Theme.display(20)).fixedSize(horizontal: false, vertical: true)
        Text("O Norte usa o teu nome nas frases que te diz. Tudo fica neste Mac.")
            .muted().fixedSize(horizontal: false, vertical: true)
        Field(placeholder: "ex: Gustavo", text: $name) { m.saveName(name) }
        Button { m.saveName(name) } label: { Text("CONTINUAR").tracking(1.4) }.norte(.primary)
        Button("Saltar") { m.saveName("") }.norte(.quiet)
    }
}

extension AppClass {
    var short: String {
        switch self {
        case .work: return "Trabalho"
        case .distraction: return "Distrai"
        case .depends: return "Depende"
        }
    }
}

struct OnboardingApps: View {
    @EnvironmentObject var m: NorteModel
    @State private var apps: [RunningApp] = []
    @State private var classes: [String: AppClass] = [:]

    var body: some View {
        Eyebrow("Classificar apps", color: Theme.focusText)
        Text("O que é trabalho e o que distrai?").font(Theme.display(18)).fixedSize(horizontal: false, vertical: true)
        Text("Só para apps sem título útil. Com a leitura de títulos ligada, o Norte percebe o tema sozinho; isto é só um ponto de partida.")
            .muted().fixedSize(horizontal: false, vertical: true)
        ScrollView {
            VStack(spacing: 6) {
                ForEach(apps) { a in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(a.name).font(Theme.body(12, .semibold)).lineLimit(1)
                        Picker(a.name, selection: binding(a.id)) {
                            ForEach(AppClass.allCases, id: \.self) { c in Text(c.short).tag(c) }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .frame(height: min(300, CGFloat(max(apps.count, 1)) * 52))
        Button { m.saveClasses(classes) } label: { Text("GUARDAR").tracking(1.4) }.norte(.primary)
        Button("Cancelar") { m.cancelClassify() }.norte(.quiet)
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
        Text(m.prefs.name.isEmpty ? "Bom dia." : "Bom dia, \(m.prefs.name).").font(Theme.display(22))
        if let c = m.carryText {
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow("Ontem ficou", color: Theme.focusText)
                Text(c).font(Theme.body(13, .semibold)).fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.focusDeep))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.focus.opacity(0.35)))
        }
        Text("O que faria de hoje um bom dia?").muted(13)
        VStack(spacing: 6) {
            ForEach(goals.indices, id: \.self) { i in
                HStack(spacing: 8) {
                    Text(String(format: "%02d", i + 1)).font(Theme.mono(12))
                        .foregroundColor(i == 0 ? Theme.focusText : Theme.muted).frame(width: 20, alignment: .leading)
                    Field(placeholder: i == 0 ? "Objetivo 1" : "Opcional", text: $goals[i])
                }
            }
        }
        Text("A ordem é a prioridade. Só três, de propósito.").muted(11)
        Button { m.startDay(goals) } label: { Text("COMEÇAR O DIA").tracking(1.4) }.norte(.primary)
        HStack(spacing: 6) {
            Button("Saltar por hoje") { m.skipDay() }.norte(.quiet)
            Button("Agora não") { m.morningLater() }.norte(.quiet)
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
        Eyebrow("Último passo", color: Theme.focusText)
        Text("Posso ler o título da janela da frente?").font(Theme.display(18)).fixedSize(horizontal: false, vertical: true)
        Text("Assim percebo o tema e não só a app. Ex: \"NeuroBuddy Benchmarking – Claude\" no browser conta como trabalho na tarefa certa, e o YouTube não.")
            .muted().fixedSize(horizontal: false, vertical: true)
        VStack(alignment: .leading, spacing: 6) {
            Label("O título é lido no momento e esquecido", systemImage: "checkmark")
            Label("Ao fim do dia só ficam minutos por objetivo", systemImage: "checkmark")
            Label("Nada sai deste Mac", systemImage: "checkmark")
        }
        .font(Theme.body(12))
        .foregroundColor(Theme.soft)
        Text("O macOS vai abrir Definições → Privacidade → Acessibilidade. Liga o Norte na lista.")
            .muted(11).fixedSize(horizontal: false, vertical: true)
        Button { m.allowTitles() } label: { Text("PERMITIR").tracking(1.4) }.norte(.primary)
        Button("Agora não (só vejo a app)") { m.skipTitles() }.norte(.quiet)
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
                    .font(.system(size: 15))
                    .foregroundColor(goal.done ? Theme.focus : Theme.muted)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(goal.done ? "Marcar \(goal.text) por fazer" : "Marcar \(goal.text) feito")
            Text(goal.text)
                .font(Theme.body(13))
                .strikethrough(goal.done)
                .foregroundColor(goal.done ? Theme.muted : Theme.ink)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture { pick?() }
        }
        .frame(minHeight: 30)
    }
}

/// Linha em modo de edição: renomear ou apagar.
struct GoalEditRow: View {
    @EnvironmentObject var m: NorteModel
    let index: Int
    @State private var text = ""
    var body: some View {
        HStack(spacing: 6) {
            Field(placeholder: "Objetivo", text: $text) { m.renameGoal(index, text) }
                .onAppear { if m.goals.indices.contains(index) { text = m.goals[index].text } }
            IconButton(symbol: "trash", label: "Apagar objetivo") { m.deleteGoal(index) }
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
                    Eyebrow(m.allDone ? "Hoje · \(m.doneCount) de \(m.goals.count)" : "Hoje",
                            color: m.allDone ? Theme.focusText : Theme.muted)
                    Spacer()
                    if !m.editingGoals { Segments(total: m.goals.count, done: m.doneCount) }
                    IconButton(symbol: m.editingGoals ? "checkmark" : "pencil",
                               label: m.editingGoals ? "Terminar edição" : "Editar objetivos",
                               active: m.editingGoals) {
                        if m.editingGoals { m.editingGoals = false } else { m.editingGoals = true }
                    }
                }
                .padding(.bottom, 4)
                if m.editingGoals {
                    VStack(spacing: 6) {
                        ForEach(m.goals.indices, id: \.self) { i in GoalEditRow(index: i).id("\(i)-\(m.goals[i].text)") }
                        if m.canAddGoal {
                            Field(placeholder: "Juntar objetivo", text: $newGoal) { m.addGoal(newGoal); newGoal = "" }
                        }
                    }
                    Text("Enter guarda cada linha.").muted(11).padding(.top, 2)
                } else {
                    ForEach(m.goals.indices, id: \.self) { i in
                        let g = m.goals[i]
                        GoalRow(goal: g, toggle: { m.toggleGoal(i) },
                                pick: (onPick == nil || g.done) ? nil : { onPick?(g.text) })
                    }
                    if m.goals.count >= Core.shared.day.maxGoals && !m.allDone {
                        HStack(spacing: 6) {
                            Image(systemName: "lock").font(.system(size: 10))
                            Text("A 4.ª abre depois destas três").font(Theme.body(11))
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
            Text("Fizeste o que disseste que ias fazer.").font(Theme.display(16)).fixedSize(horizontal: false, vertical: true)
            Text("Os três estão feitos. Mais uma, ou fechamos aqui?").font(Theme.body(12)).foregroundColor(Theme.soft)
            Button { m.openClose() } label: { Text("FECHAR O DIA").font(Theme.mono(11, .bold)).tracking(1.4) }.norte(.solid)
            Button("Só mais uma (abre a 4.ª)") { m.extraGoalOpen = true }.norte(.ghost)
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
        if m.needsPlan && !m.editingGoals {
            HStack(spacing: 8) {
                Text(m.prefs.isWorkday(m.now) ? "Ainda sem objetivos para hoje." : "Dia de folga. Sem objetivos.")
                    .muted().frame(maxWidth: .infinity, alignment: .leading)
                Button("Planear") { m.planNow() }.buttonStyle(ChipStyle(selected: false)).frame(width: 80)
            }
        }
        if m.allDone && !m.extraGoalOpen && m.plan?.closed != true && m.goals.count == Core.shared.day.maxGoals {
            DoneCard()
        }
        GoalsList { task = $0 }
        if m.extraGoalOpen {
            Field(placeholder: "A 4.ª (e última) de hoje", text: $extra) { m.addGoal(extra); extra = "" }
        }
        Eyebrow("Vais fazer o quê?")
        Field(placeholder: m.goals.isEmpty ? "ex: rever o ecrã 3" : "Escolhe um objetivo acima ou escreve", text: $task) { start() }
        HStack(spacing: 6) {
            ForEach(Core.shared.session.minutes, id: \.self) { mm in
                Button("\(mm)m") { minutes = mm }.buttonStyle(ChipStyle(selected: minutes == mm))
            }
        }
        Button("Começar") { start() }.norte(.solid)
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

// MARK: - Foco

struct FocusView: View {
    @EnvironmentObject var m: NorteModel
    var body: some View {
        Header()
        if let s = m.session {
            HStack(spacing: 14) {
                ZStack {
                    Ring(progress: m.progress, size: 84, line: 8)
                    Text("\(m.minutesLeft)").font(Theme.display(24))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Faltam \(m.minutesLeft) de \(s.minutes) minutos")
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow("Agora · min de \(s.minutes)")
                    Text(s.task).font(Theme.display(16)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: 6) {
                Button(m.snoozed ? "Silenciado" : "Silenciar") { m.toggleSnooze() }.norte(.ghost)
                Button("Terminar") { m.stop() }.norte(.ghost)
            }
        }
        Rectangle().fill(Theme.line).frame(height: 1)
        GoalsList()
        Footer()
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
                    Eyebrow("Para onde foi o tempo")
                    Spacer()
                    Text("\(L.onGoalsPct)% nos objetivos").font(Theme.mono(10)).foregroundColor(Theme.focusText)
                }
                ForEach(m.goals.indices, id: \.self) { i in
                    TimeBar(label: m.goals[i].text, minutes: L.minutes(goal: i), color: Theme.focus, max: maxMinutes)
                }
                ForEach(others.indices, id: \.self) { i in
                    TimeBar(label: others[i].app, minutes: others[i].minutes, color: Color(hex: 0x7A7570), max: maxMinutes)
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
        Text("Fechar o dia").font(Theme.display(20))
        Text("Deixa o contexto pronto para amanhã.").muted()
        TimeSummary()
        Eyebrow("O que ficou feito?")
        if m.goals.isEmpty {
            Text("Sem objetivos hoje.").muted(13)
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
            Eyebrow("O que fica em aberto?")
            Field(placeholder: "opcional", text: $open)
            Eyebrow("Primeiro passo de amanhã", color: Theme.focusText)
            Field(placeholder: "ex: abrir o ficheiro X e rever o ecrã 3", text: $next) { submit() }
        }
        Button { submit() } label: { Text("FECHAR O DIA").tracking(1.4) }.norte(.primary)
        Button("Agora não") { m.showClose = false }.norte(.quiet)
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
                    Ring(progress: m.progress, size: 30, line: 4)
                } else {
                    Image(systemName: "circle.circle").font(.system(size: 20)).foregroundColor(Theme.focusText)
                }
                Text(m.session?.task ?? (m.goals.isEmpty ? "Norte" : "\(m.doneCount) de \(m.goals.count) feitos"))
                    .font(Theme.body(13, .semibold)).lineLimit(1)
                    .frame(maxWidth: 170, alignment: .leading)
                if m.session != nil {
                    Text("\(m.minutesLeft)m").font(Theme.mono(12)).foregroundColor(Theme.muted)
                }
                if !m.goals.isEmpty {
                    HStack(spacing: 2) {
                        ForEach(m.goals.indices, id: \.self) { i in
                            Circle().fill(m.goals[i].done ? Theme.focus : Color(hex: 0x2A2A2A)).frame(width: 6, height: 6)
                        }
                    }
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 16)
            .frame(height: 48)
            .background(Capsule().fill(Theme.surface))
            .overlay(Capsule().stroke(Theme.line))
            .foregroundColor(Theme.ink)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Abrir o Norte")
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
        .preferredColorScheme(.dark)
    }
}

struct ToastView: View {
    @EnvironmentObject var m: NorteModel
    let n: Nudge

    var body: some View {
        Card(width: 340) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "location.north.circle.fill").font(.system(size: 16)).foregroundColor(Theme.focusText)
                Text(n.text).font(Theme.body(14)).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                IconButton(symbol: m.prefs.voiceOn ? "headphones" : "text.alignleft",
                           label: m.prefs.voiceOn ? "Avisos em áudio (ligado). Mudar para só escrito" : "Avisos só escritos. Mudar para áudio",
                           active: m.prefs.voiceOn) { m.toggleVoice() }
                IconButton(symbol: "xmark", label: "Fechar aviso") { m.nudge = nil }
            }
            actions
        }
        .task(id: n.id) {
            // Desaparece sozinho, exceto os que esperam resposta.
            guard !n.sticky else { return }
            try? await Task.sleep(nanoseconds: UInt64(m.toastSeconds * 1_000_000_000))
            if m.nudge?.id == n.id { m.nudge = nil }
        }
    }

    @ViewBuilder private var actions: some View {
        switch n.kind {
        case .drift:
            HStack(spacing: 6) {
                Button("Volto já") { m.nudgeBack() }.norte(.solid)
                Button("Faz parte") { m.nudgeBelongs() }.norte(.ghost)
                    .help("Isto faz parte da tarefa: o Norte aprende e não volta a avisar por isto")
                Button("Mudei") { m.nudgeSwitched() }.norte(.ghost)
                    .help("Mudei de tarefa: termina a sessão")
            }
        case .otherGoal(let g):
            HStack(spacing: 6) {
                Button("Mudar para aí") { m.switchSession(toGoal: g) }.norte(.solid)
                Button("Continuo") { m.nudge = nil }.norte(.ghost)
            }
        case .forgotSession(let g):
            HStack(spacing: 6) {
                Button("Começar \(Core.shared.session.defaultMinutes)m") { m.startForgotten(goal: g) }.norte(.solid)
                Button("Agora não") { m.nudge = nil }.norte(.ghost)
            }
        case .askHeadphones(let device):
            HStack(spacing: 6) {
                Button("São fones") { m.answerHeadphones(device, true) }.norte(.solid)
                Button("É coluna") { m.answerHeadphones(device, false) }.norte(.ghost)
            }
        case .closePrompt:
            HStack(spacing: 6) {
                Button("Fechar o dia") { m.openClose() }.norte(.solid)
                Button("Agora não") { m.nudge = nil }.norte(.ghost)
            }
        case .reportReady:
            HStack(spacing: 6) {
                Button("Exportar relatório") { m.exportReport() }.norte(.solid)
                Button("Depois") { m.nudge = nil }.norte(.ghost)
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
            Eyebrow("Últimos 7 dias", color: Theme.focusText)
            Spacer()
            IconButton(symbol: "xmark", label: "Fechar a semana") { m.showWeek = false }
        }
        Text("A tua semana").font(Theme.display(20))
        if r.isEmpty {
            Text("Ainda não há dados. O Norte começa a contar quando planeias o dia ou abres uma sessão.")
                .muted().fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(spacing: 6) {
                WeekStat(value: hm(r.goalMinutes), label: "nos objetivos")
                WeekStat(value: "\(r.goalsDone)/\(r.goalsTotal)", label: "objetivos")
                WeekStat(value: "\(r.nudges)", label: "avisos")
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Eyebrow("Por dia")
                    Spacer()
                    Text("\(r.onGoalsPct)% nos objetivos").font(Theme.mono(10)).foregroundColor(Theme.focusText)
                }
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(r.days.indices, id: \.self) { i in
                        DayColumn(day: r.days[i], max: maxDay(r))
                    }
                }
                .frame(height: 92)
                HStack(spacing: 12) {
                    Legend(color: Theme.focus, text: "objetivos")
                    Legend(color: Color(hex: 0x7A7570), text: "fora")
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.surface2))

            if !r.topApps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("Fora dos objetivos")
                    let top = r.topApps
                    ForEach(top.indices, id: \.self) { i in
                        TimeBar(label: top[i].app, minutes: top[i].minutes, color: Color(hex: 0x7A7570), max: top.first?.minutes ?? 1)
                    }
                }
            }
            if let h = r.peakHour {
                Text("O teu pico de dispersão é por volta das \(h)h. Experimenta pôr aí uma tarefa curta.")
                    .font(Theme.body(12)).foregroundColor(Theme.soft).fixedSize(horizontal: false, vertical: true)
            }
        }
        Text("Só minutos por app e por objetivo, neste Mac. Nunca títulos. Guarda 14 dias.")
            .muted(10).fixedSize(horizontal: false, vertical: true)
    }

    private func maxDay(_ r: WeekReport) -> Int { max(1, r.days.map { $0.goalMinutes + $0.otherMinutes }.max() ?? 1) }

    private func hm(_ minutes: Int) -> String {
        minutes >= 60 ? "\(minutes / 60)h\(String(format: "%02d", minutes % 60))" : "\(minutes)m"
    }
}

struct WeekStat: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(Theme.display(16))
            Text(label).font(Theme.body(10)).foregroundColor(Theme.muted)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.surface2))
    }
}

struct DayColumn: View {
    let day: DaySummary
    let max: Int
    private static let letters = ["D", "S", "T", "Q", "Q", "S", "S"]

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { g in
                VStack(spacing: 1) {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 2).fill(Color(hex: 0x7A7570))
                        .frame(height: g.size.height * CGFloat(day.otherMinutes) / CGFloat(Swift.max(max, 1)))
                    RoundedRectangle(cornerRadius: 2).fill(Theme.focus)
                        .frame(height: g.size.height * CGFloat(day.goalMinutes) / CGFloat(Swift.max(max, 1)))
                }
            }
            Text(letter).font(Theme.mono(9)).foregroundColor(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.date): \(day.goalMinutes) minutos nos objetivos, \(day.otherMinutes) fora")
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
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 8, height: 8)
            Text(text).font(Theme.body(10)).foregroundColor(Theme.muted)
        }
    }
}
