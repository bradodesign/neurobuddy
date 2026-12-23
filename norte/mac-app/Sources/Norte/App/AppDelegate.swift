import AppKit
import Combine
import SwiftUI

/// Liga o sistema (barra de menu, janelas, atalho, sinais do macOS) ao NorteModel.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = NorteModel()
    private let bar = MenuBar()
    private let prefsWindow = PrefsWindow()
    private var widget: PanelController!
    private var toast: PanelController!
    private var hotKey: HotKey?
    private var timers: [Timer] = []
    private var bag = Set<AnyCancellable>()
    private var lastScreen: NorteModel.Screen?

    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.setActivationPolicy(.accessory)
        model.applyLook()

        model.notifier = Notifier(bar: bar)
        model.openPrefs = { [weak self] in self?.openPrefs() }

        widget = PanelController(root: WidgetRoot().environmentObject(model), anchor: .bottomRight, remember: "norte.widget.corner")
        toast = PanelController(root: ToastRoot().environmentObject(model), anchor: .menuBar(bar))

        bar.onClick = { [weak self] in self?.toggleVisible() }
        bar.menuProvider = { [weak self] in self?.buildMenu() ?? NSMenu() }
        hotKey = HotKey { [weak self] in self?.toggleVisible() }      // ⌥⌘N

        // Sempre que o modelo muda, atualiza janelas e barra de menu.
        model.objectWillChange
            .sink { [weak self] _ in DispatchQueue.main.async { self?.sync() } }
            .store(in: &bag)

        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(appChanged(_:)),
                       name: NSWorkspace.didActivateApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)

        timers = [
            Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.model.tick() },
            Timer.scheduledTimer(withTimeInterval: Core.shared.context.pollSeconds, repeats: true) { [weak self] _ in self?.model.pollContext() },
        ]
        timers.forEach { $0.tolerance = 2 }

        model.tick()
        sync()
    }

    private func toggleVisible() {
        model.visible.toggle()
        if model.visible { model.collapsed = false }
    }

    private func sync() {
        bar.base = model.statusTitle
        bar.dimmed = model.snoozed
        if model.visible { widget.show() } else { widget.hide() }
        if model.nudge != nil, model.size == .hidden { toast.show() } else { toast.hide() }

        // Ecrãs onde se escreve: dar foco ao teclado uma vez, quando aparecem.
        let s = model.screen
        if s != lastScreen {
            lastScreen = s
            let typing: [NorteModel.Screen] = [.onboarding, .setupApps, .permission, .classify, .morning, .close]
            if model.visible, !model.collapsed, typing.contains(s) { widget.focus() }
        }
    }

    // MARK: menu (clique direito no ícone)

    private func buildMenu() -> NSMenu {
        let m = NSMenu()
        func add(_ title: String, _ action: Selector, _ key: String = "", _ mods: NSEvent.ModifierFlags = [.command]) {
            let i = m.addItem(withTitle: title, action: action, keyEquivalent: key)
            i.keyEquivalentModifierMask = mods
            i.target = self
        }
        add(model.visible ? "Hide Norte" : "Show Norte", #selector(toggleVisibleAction), "n", [.command, .option])
        m.addItem(.separator())
        add("Large: everything", #selector(sizeLarge))
        m.items.last?.state = model.size == .large ? .on : .off
        add("Small: one line", #selector(sizeSmall))
        m.items.last?.state = model.size == .small ? .on : .off
        add("Hidden: only up here", #selector(sizeHidden))
        m.items.last?.state = model.size == .hidden ? .on : .off
        m.addItem(.separator())
        if model.needsPlan { add("Plan the day", #selector(planDay)) }
        if model.plan != nil, model.plan?.closed == false { add("Close the day…", #selector(closeDay)) }
        m.addItem(.separator())
        add("Your week…", #selector(openWeek))
        add("Monthly report…", #selector(exportReport))
        add("Classify apps…", #selector(reclassify))
        add("Settings…", #selector(openPrefsAction), ",")
        m.addItem(.separator())
        m.addItem(withTitle: "Quit Norte", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return m
    }

    @objc private func toggleVisibleAction() { toggleVisible() }
    @objc private func sizeLarge() { model.size = .large }
    @objc private func sizeSmall() { model.size = .small }
    @objc private func sizeHidden() { model.size = .hidden }
    @objc private func planDay() { model.planNow() }
    @objc private func closeDay() { model.openClose() }
    @objc private func openWeek() { model.openWeek() }
    @objc private func exportReport() { model.exportReport() }
    @objc private func reclassify() { model.reclassify() }
    @objc private func openPrefsAction() { openPrefs() }

    private func openPrefs() { prefsWindow.show(model: model) }

    // MARK: sinais do sistema

    @objc private func appChanged(_ n: Notification) {
        let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        model.appActivated(app?.bundleIdentifier)
    }

    @objc private func woke() { model.tick() }
}
