import AVFoundation
import AppKit
import SwiftUI

/// Preferências no estilo do Norte (substitui a janela cinzenta da v0.4).
struct PrefsView: View {
    @EnvironmentObject var m: NorteModel
    @State private var draft = Prefs()
    @State private var loaded = false
    @State private var voice = Voice()
    var close: () -> Void = {}

    private let days: [(Int, String)] = [(2, "S"), (3, "T"), (4, "Q"), (5, "Q"), (6, "S"), (7, "S"), (1, "D")]
    private var voices: [AVSpeechSynthesisVoice] { Voice.ptVoices() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow("Norte · UX Messy", color: Theme.focusText)
                    Text("Preferências").font(Theme.display(26))
                }

                section("Como queres que te trate?") {
                    Field(placeholder: "ex: Gustavo", text: $draft.name)
                }

                section("Avisos") {
                    Toggle("Falar comigo (voz)", isOn: $draft.voiceOn)
                    Toggle("Só com fones (pergunta na 1.ª vez para cada dispositivo Bluetooth)", isOn: $draft.headphonesOnly)
                    HStack {
                        Text("Volume").muted()
                        Slider(value: $draft.volume, in: 0.1...1)
                    }
                    Picker("Voz do sistema (quando não há vozes gravadas)", selection: voiceBinding) {
                        Text("Por defeito").tag("")
                        ForEach(voices, id: \.identifier) { v in Text(v.name).tag(v.identifier) }
                    }
                    HStack(spacing: 8) {
                        Button("Testar voz") {
                            voice.speak(Phrases.say(.stuck, name: draft.name), voiceID: draft.voiceID, volume: draft.volume)
                        }.norte(.ghost).frame(width: 120)
                        if !(draft.btHeadphones ?? [:]).isEmpty {
                            Button("Esquecer dispositivos Bluetooth") { draft.btHeadphones = [:] }.norte(.quiet)
                        }
                    }
                    Toggle("Também mostrar notificação do sistema", isOn: $draft.banner)
                }

                section("Sensibilidade") {
                    Picker("", selection: $draft.sensitivity) {
                        Text("Baixa").tag(1)
                        Text("Média").tag(2)
                        Text("Alta").tag(3)
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    Text("Se ignorares os avisos, o Norte espaça-os sozinho.").muted(11)
                }

                section("Dias de trabalho") {
                    HStack(spacing: 6) {
                        ForEach(days, id: \.0) { d in
                            Button(d.1) { toggleDay(d.0) }
                                .buttonStyle(ChipStyle(selected: workdays.contains(d.0)))
                                .accessibilityLabel(dayName(d.0))
                        }
                    }
                    Text("Nos outros dias não há Arranque nem sugestões. O widget continua disponível.").muted(11)
                    Picker("Sugerir fechar o dia a partir das", selection: closeHourBinding) {
                        ForEach(12...22, id: \.self) { h in Text("\(h)h").tag(h) }
                    }
                }

                section("Contexto") {
                    Toggle("Ler o título da janela da frente", isOn: readTitlesBinding)
                    HStack(spacing: 8) {
                        Circle().fill(m.titlesAllowed ? Theme.focus : Theme.brand).frame(width: 8, height: 8)
                        Text(m.titlesAllowed ? "Permissão de Acessibilidade ativa" : "Falta a permissão de Acessibilidade").font(Theme.body(12))
                        Spacer()
                        if !m.titlesAllowed {
                            Button("Abrir Definições") { ContextReader.requestTrust(); ContextReader.openAccessibilitySettings() }
                                .norte(.ghost).frame(width: 140)
                        }
                    }
                    Text("O título é lido no momento e esquecido. Ao fim do dia só ficam minutos por objetivo. Depois de cada atualização do Norte, o macOS pode pedir para voltares a ligar a permissão.")
                        .muted(11).fixedSize(horizontal: false, vertical: true)
                    Button("Classificar apps…") { m.reclassify(); close() }.norte(.quiet).frame(width: 160)
                }

                HStack(spacing: 8) {
                    Button { m.setPrefs(draft); close() } label: { Text("GUARDAR").tracking(1.4) }.norte(.primary)
                    Button("Cancelar") { close() }.norte(.ghost)
                }
                Text("Norte v\(Core.shared.version) · um projeto UX Messy").font(Theme.mono(10)).foregroundColor(Theme.muted)
            }
            .padding(28)
            .frame(width: 460, alignment: .leading)
        }
        .frame(width: 460, height: 640)
        .background(Theme.bg)
        .foregroundColor(Theme.ink)
        .toggleStyle(.switch)
        .tint(Theme.focus)
        .preferredColorScheme(.dark)
        .onAppear { if !loaded { draft = m.prefs; loaded = true } }
    }

    @ViewBuilder private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow(title)
            content()
        }
        .font(Theme.body(13))
    }

    private var workdays: Set<Int> { draft.workdaysValue }
    private func toggleDay(_ d: Int) {
        var s = workdays
        if s.contains(d) { s.remove(d) } else { s.insert(d) }
        draft.workdays = s.sorted()
    }
    private func dayName(_ d: Int) -> String {
        ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"][max(0, min(6, d - 1))]
    }

    private var voiceBinding: Binding<String> {
        Binding(get: { draft.voiceID ?? "" }, set: { draft.voiceID = $0.isEmpty ? nil : $0 })
    }
    private var closeHourBinding: Binding<Int> {
        Binding(get: { draft.closeHourValue }, set: { draft.closeHour = $0 })
    }
    private var readTitlesBinding: Binding<Bool> {
        Binding(get: { draft.readTitlesValue }, set: {
            draft.readTitles = $0
            if $0 && !m.titlesAllowed { ContextReader.requestTrust() }
        })
    }
}

/// Janela das Preferências (uma só).
final class PrefsWindow {
    private var window: NSWindow?

    func show(model: NorteModel) {
        if let w = window { w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 640),
                         styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isReleasedWhenClosed = false
        w.appearance = NSAppearance(named: .darkAqua)
        w.backgroundColor = NSColor(red: 8 / 255, green: 8 / 255, blue: 8 / 255, alpha: 1)
        w.contentView = NSHostingView(rootView: PrefsView(close: { [weak w] in w?.close() }).environmentObject(model))
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }
}
