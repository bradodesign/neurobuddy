import AppKit
import SwiftUI

/// As definições, com as mesmas peças do resto do Norte. Cada mudança fica guardada logo, e vê-se logo.
struct PrefsView: View {
    @EnvironmentObject var m: NorteModel
    var close: () -> Void = {}

    private let days: [(Int, String, String)] = [(2, "M", "Monday"), (3, "T", "Tuesday"), (4, "W", "Wednesday"), (5, "T", "Thursday"),
                                                 (6, "F", "Friday"), (7, "S", "Saturday"), (1, "S", "Sunday")]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    NorteMark(size: Theme.s(28), color: Theme.ink)
                    Text("Settings").font(Theme.display(26))
                }
                .padding(.bottom, 6)
                Text("Changes are saved as you make them.").muted()

                section("You") {
                    Text("What should I call you?")
                    Field(placeholder: "e.g. Sam", text: bind(\.name))
                }
                section("Look") {
                    Text("Colours")
                    Choice("Colours", [.init("", "Match my Mac", symbol: "circle.lefthalf.filled"), .init("light", "Light", symbol: "sun.max"),
                                       .init("dark", "Dark", symbol: "moon")], look)
                    Text("Size of everything").padding(.top, 4)
                    Choice("Size of everything", [.init(1, "Small"), .init(2, "Medium"), .init(3, "Large")], textSize)
                }
                section("When you drift") {
                    Text("How often should I ask?")
                    Choice("How often should I ask?", [.init(1, "Rarely"), .init(2, "Sometimes"), .init(3, "Often")], bind(\.sensitivity))
                    hint("If you ignore the questions, Norte spaces them out by itself.")
                    Toggle("Also show a macOS notification", isOn: bind(\.banner))
                }
                section("Your day") {
                    Text("Workdays")
                    HStack(spacing: 0) {
                        ForEach(days, id: \.0) { d in day(d) }
                    }
                    hint("On other days Norte doesn't ask you to plan. You can still use it.")
                    Text("Suggest closing the day from").padding(.top, 4)
                    HourStepper(label: "Suggest closing the day from", hour: closeHour, range: 12...22)
                }
                section("What Norte sees") {
                    Toggle("Read the title of the front window", isOn: readTitles)
                    hint("It is read in the moment and forgotten. Only minutes per goal stay, on this Mac.")
                    if m.prefs.readTitlesValue && !m.titlesAllowed {
                        Text("macOS still has to allow it. After an update, it may ask again.")
                            .font(Theme.body(13, .semibold)).fixedSize(horizontal: false, vertical: true)
                        Button("Open macOS Settings") { ContextReader.requestTrust(); ContextReader.openAccessibilitySettings() }.norte(.soft)
                    }
                    Button("Choose what's work and what distracts") { m.reclassify(); close() }.norte(.soft)
                }
                section("Help") {
                    Button("Show me the tips again") { m.showTips(); close() }.norte(.soft)
                }
                Text("Norte v\(Core.shared.version), a UX Messy project").muted().padding(.top, 6)
            }
            .padding(Theme.s(22))
        }
        .frame(width: Theme.s(430))
        .frame(minHeight: 420, maxHeight: .infinity)
        .background(Theme.bg)
        .foregroundColor(Theme.ink)
        .font(Theme.body(14))
        .toggleStyle(NorteSwitch())
        .id(m.prefs.textSizeValue)
    }

    @ViewBuilder private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(Theme.display(18))
            content()
        }
        .padding(Theme.s(16))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20).fill(Theme.surface2))
    }

    private func hint(_ t: String) -> some View { Text(t).muted().fixedSize(horizontal: false, vertical: true) }

    private func day(_ d: (Int, String, String)) -> some View {
        let on = m.prefs.workdaysValue.contains(d.0)
        return Button {
            var s = m.prefs.workdaysValue
            if on { s.remove(d.0) } else { s.insert(d.0) }
            change { $0.workdays = s.sorted() }
        } label: {
            Text(d.1).font(Theme.body(13, .semibold))
                .foregroundColor(on ? Theme.onBrand : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: Theme.s(34))
                .background(RoundedRectangle(cornerRadius: 12).fill(on ? Theme.brand : Theme.press))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(d.2)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func change(_ edit: (inout Prefs) -> Void) {
        var p = m.prefs
        edit(&p)
        m.setPrefs(p)
    }
    private func bind<T>(_ key: WritableKeyPath<Prefs, T>) -> Binding<T> {
        Binding(get: { m.prefs[keyPath: key] }, set: { v in change { $0[keyPath: key] = v } })
    }
    private var look: Binding<String> {
        Binding(get: { m.prefs.look ?? "" }, set: { v in change { $0.look = v.isEmpty ? nil : v } })
    }
    private var textSize: Binding<Int> {
        Binding(get: { m.prefs.textSizeValue }, set: { v in change { $0.textSize = v } })
    }
    private var closeHour: Binding<Int> {
        Binding(get: { m.prefs.closeHourValue }, set: { v in change { $0.closeHour = v } })
    }
    private var readTitles: Binding<Bool> {
        Binding(get: { m.prefs.readTitlesValue }, set: { v in
            change { $0.readTitles = v }
            if v && !m.titlesAllowed { ContextReader.requestTrust() }
        })
    }
}

/// Janela das Preferências (uma só).
final class PrefsWindow {
    private var window: NSWindow?

    func show(model: NorteModel) {
        if let w = window { w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); return }
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Theme.s(430), height: min(760, (NSScreen.main?.visibleFrame.height ?? 800) - 60)),
                         styleMask: [.titled, .closable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isReleasedWhenClosed = false
        w.backgroundColor = Theme.nsBg
        w.contentView = NSHostingView(rootView: PrefsView(close: { [weak w] in w?.close() }).environmentObject(model))
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }
}
