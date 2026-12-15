import AVFoundation
import AppKit

/// Configurador (nome, voz, sensibilidade, classificação de apps). Tudo local.
final class PrefsUI: NSObject {
    private var window: NSWindow?
    private var onSave: ((Prefs) -> Void)?
    private var draft = Prefs()
    private let voice = Voice()

    private var nameField = NSTextField()
    private var voiceCheck = NSButton()
    private var voicePopup = NSPopUpButton()
    private var voiceList: [AVSpeechSynthesisVoice] = []
    private var volume = NSSlider()
    private var phones = NSButton()
    private var banner = NSButton()
    private var sens = NSSegmentedControl()
    private var closeHour = NSPopUpButton()
    private let hours = Array(12...22)

    // MARK: primeira utilização

    func askName() -> String? {
        let a = NSAlert()
        a.messageText = "Como queres que te trate?"
        a.informativeText = "O Norte usa isto nas frases que te diz. Podes mudar depois."
        let f = NSTextField(frame: NSRect(x: 0, y: 0, width: 240, height: 24))
        f.placeholderString = "ex: Gustavo"
        a.accessoryView = f
        a.addButton(withTitle: "Continuar")
        a.addButton(withTitle: "Saltar")
        a.window.initialFirstResponder = f
        NSApp.activate(ignoringOtherApps: true)
        guard a.runModal() == .alertFirstButtonReturn else { return nil }
        let v = f.stringValue.trimmingCharacters(in: .whitespaces)
        return v.isEmpty ? nil : v
    }

    func classifyApps(current p: Prefs) -> [String: AppClass] {
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != nil }
            .sorted { ($0.localizedName ?? "") < ($1.localizedName ?? "") }

        var popups: [(String, NSPopUpButton)] = []
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6

        for a in apps {
            let bid = a.bundleIdentifier!
            let label = NSTextField(labelWithString: a.localizedName ?? bid)
            label.widthAnchor.constraint(equalToConstant: 220).isActive = true
            let pop = NSPopUpButton(frame: .zero, pullsDown: false)
            pop.addItems(withTitles: AppClass.allCases.map { $0.label })
            pop.selectItem(at: AppClass.allCases.firstIndex(of: p.cls(for: bid)) ?? 0)
            let row = NSStackView(views: [label, pop])
            row.orientation = .horizontal
            row.spacing = 8
            stack.addArrangedSubview(row)
            popups.append((bid, pop))
        }
        stack.setFrameSize(stack.fittingSize)

        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 380, height: 300))
        scroll.hasVerticalScroller = true
        scroll.documentView = stack
        stack.scroll(NSPoint(x: 0, y: stack.frame.height))

        let alert = NSAlert()
        alert.messageText = "O que é trabalho e o que distrai?"
        alert.informativeText = "Marca as apps abertas agora. \"Depende\" conta trocas mas não conta como distração."
        alert.accessoryView = scroll
        alert.addButton(withTitle: "Guardar")
        alert.addButton(withTitle: "Saltar")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return p.classes }

        var out = p.classes
        for (bid, pop) in popups { out[bid] = AppClass.allCases[pop.indexOfSelectedItem] }
        return out
    }

    // MARK: janela de preferências

    func showPrefs(_ p: Prefs, onSave: @escaping (Prefs) -> Void) {
        draft = p
        self.onSave = onSave

        nameField = NSTextField(string: p.name)
        nameField.placeholderString = "Como queres que te trate?"
        nameField.widthAnchor.constraint(equalToConstant: 260).isActive = true

        voiceCheck = NSButton(checkboxWithTitle: "Falar nos auscultadores", target: nil, action: nil)
        voiceCheck.state = p.voiceOn ? .on : .off

        voiceList = Voice.ptVoices()
        voicePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        voicePopup.addItem(withTitle: "Voz por defeito")
        voicePopup.addItems(withTitles: voiceList.map { $0.name })
        if let id = p.voiceID, let i = voiceList.firstIndex(where: { $0.identifier == id }) {
            voicePopup.selectItem(at: i + 1)
        }

        volume = NSSlider(value: Double(p.volume), minValue: 0.1, maxValue: 1.0, target: nil, action: nil)
        volume.widthAnchor.constraint(equalToConstant: 200).isActive = true

        phones = NSButton(checkboxWithTitle: "Só falar se houver auscultadores ligados", target: nil, action: nil)
        phones.state = p.headphonesOnly ? .on : .off

        banner = NSButton(checkboxWithTitle: "Também mostrar notificação no canto", target: nil, action: nil)
        banner.state = p.banner ? .on : .off

        sens = NSSegmentedControl(labels: ["Baixa", "Média", "Alta"], trackingMode: .selectOne, target: nil, action: nil)
        sens.selectedSegment = max(0, min(2, p.sensitivity - 1))

        closeHour = NSPopUpButton(frame: .zero, pullsDown: false)
        closeHour.addItems(withTitles: hours.map { "\($0)h" })
        closeHour.selectItem(at: hours.firstIndex(of: p.closeHourValue) ?? 5)

        let test = NSButton(title: "Testar voz", target: self, action: #selector(testVoice))
        let apps = NSButton(title: "Classificar apps…", target: self, action: #selector(reclassify))
        let save = NSButton(title: "Guardar", target: self, action: #selector(saveAndClose))
        save.keyEquivalent = "\r"

        let stack = NSStackView(views: [
            NSTextField(labelWithString: "Nome"), nameField,
            voiceCheck, voicePopup,
            NSTextField(labelWithString: "Volume"), volume,
            phones, banner,
            NSTextField(labelWithString: "Sensibilidade dos avisos"), sens,
            NSTextField(labelWithString: "Sugerir fechar o dia a partir das"), closeHour,
            NSStackView(views: [test, apps, save])
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)

        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 320, height: 200),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Preferências do Norte"
        w.isReleasedWhenClosed = false
        w.contentView = stack
        w.setContentSize(stack.fittingSize)
        w.center()
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }

    private func harvest() -> Prefs {
        var p = draft
        p.name = nameField.stringValue.trimmingCharacters(in: .whitespaces)
        p.voiceOn = voiceCheck.state == .on
        let i = voicePopup.indexOfSelectedItem
        p.voiceID = (i > 0 && i - 1 < voiceList.count) ? voiceList[i - 1].identifier : nil
        p.volume = volume.floatValue
        p.headphonesOnly = phones.state == .on
        p.banner = banner.state == .on
        p.sensitivity = sens.selectedSegment + 1
        p.closeHour = hours[max(0, closeHour.indexOfSelectedItem)]
        return p
    }

    @objc private func testVoice() {
        let p = harvest()
        voice.speak(Phrases.say(.stuck, name: p.name), voiceID: p.voiceID, volume: p.volume)
    }

    @objc private func reclassify() {
        var p = harvest()
        p.classes = classifyApps(current: p)
        draft = p
    }

    @objc private func saveAndClose() {
        onSave?(harvest())
        window?.close()
    }
}
