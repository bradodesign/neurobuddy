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
                    Text("Settings").font(Theme.display(26))
                }

                section("What should I call you?") {
                    Field(placeholder: "e.g. Sam", text: $draft.name)
                }

                section("Nudges") {
                    Toggle("Talk to me (voice)", isOn: $draft.voiceOn)
                    Toggle("Headphones only (asks the first time for each Bluetooth device)", isOn: $draft.headphonesOnly)
                    HStack {
                        Text("Volume").muted()
                        Slider(value: $draft.volume, in: 0.1...1)
                    }
                    Picker("System voice (when there are no recorded voices)", selection: voiceBinding) {
                        Text("Default").tag("")
                        ForEach(voices, id: \.identifier) { v in Text(v.name).tag(v.identifier) }
                    }
                    HStack(spacing: 8) {
                        Button("Test voice") {
                            voice.speak(Phrases.say(.stuck, name: draft.name), voiceID: draft.voiceID, volume: draft.volume)
                        }.norte(.ghost).frame(width: 120)
                        if !(draft.btHeadphones ?? [:]).isEmpty {
                            Button("Forget Bluetooth devices") { draft.btHeadphones = [:] }.norte(.quiet)
                        }
                    }
                    Toggle("Also show a system notification", isOn: $draft.banner)
                }

                section("Sensitivity") {
                    Picker("", selection: $draft.sensitivity) {
                        Text("Low").tag(1)
                        Text("Medium").tag(2)
                        Text("High").tag(3)
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    Text("If you ignore nudges, Norte spaces them out by itself.").muted(11)
                }

                section("Workdays") {
                    HStack(spacing: 6) {
                        ForEach(days, id: \.0) { d in
                            Button(d.1) { toggleDay(d.0) }
                                .buttonStyle(ChipStyle(selected: workdays.contains(d.0)))
                                .accessibilityLabel(dayName(d.0))
                        }
                    }
                    Text("On other days there's no Start and no suggestions. The widget is still available.").muted(11)
                    Picker("Suggest closing the day from", selection: closeHourBinding) {
                        ForEach(12...22, id: \.self) { h in Text("\(h)h").tag(h) }
                    }
                }

                section("Context") {
                    Toggle("Read the title of the front window", isOn: readTitlesBinding)
                    HStack(spacing: 8) {
                        Circle().fill(m.titlesAllowed ? Theme.focus : Theme.brand).frame(width: 8, height: 8)
                        Text(m.titlesAllowed ? "Accessibility permission on" : "Accessibility permission missing").font(Theme.body(12))
                        Spacer()
                        if !m.titlesAllowed {
                            Button("Open Settings") { ContextReader.requestTrust(); ContextReader.openAccessibilitySettings() }
                                .norte(.ghost).frame(width: 140)
                        }
                    }
                    Text("The title is read in the moment and forgotten. At the end of the day, only minutes per goal remain. After each Norte update, macOS may ask you to turn the permission on again.")
                        .muted(11).fixedSize(horizontal: false, vertical: true)
                    Button("Classify apps…") { m.reclassify(); close() }.norte(.quiet).frame(width: 160)
                }

                HStack(spacing: 8) {
                    Button { m.setPrefs(draft); close() } label: { Text("SAVE").tracking(1.4) }.norte(.primary)
                    Button("Cancel") { close() }.norte(.ghost)
                }
                Text("Norte v\(Core.shared.version) · a UX Messy project").font(Theme.mono(10)).foregroundColor(Theme.muted)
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
        ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][max(0, min(6, d - 1))]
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
