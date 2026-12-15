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
        NSApp.appearance = NSAppearance(named: .darkAqua)

        model.notifier = Notifier(bar: bar)
        model.openPrefs = { [weak self] in self?.openPrefs() }

        widget = PanelController(root: WidgetRoot().environmentObject(model), anchor: .bottomRight, remember: "norte.widget.corner")
        toast = PanelController(root: ToastRoot().environmentObject(model), anchor: .above(widget))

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
        if model.nudge != nil { toast.show() } else { toast.hide() }

        // Ecrãs onde se escreve: dar foco ao teclado uma vez, quando aparecem.
        let s = model.screen
        if s != lastScreen {
            lastScreen = s
            let typing: [NorteModel.Screen] = [.onboarding, .permission, .classify, .morning, .close]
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
        add(model.visible ? "Esconder o Norte" : "Mostrar o Norte", #selector(toggleVisibleAction), "n", [.command, .option])
        if model.needsPlan { add("Planear o dia", #selector(planDay)) }
        if model.plan != nil, model.plan?.closed == false { add("Fechar o dia…", #selector(closeDay)) }
        m.addItem(.separator())
        add("A tua semana…", #selector(openWeek))
        add("Relatório do mês…", #selector(exportReport))
        add("Classificar apps…", #selector(reclassify))
        add("Preferências…", #selector(openPrefsAction), ",")
        m.addItem(.separator())
        m.addItem(withTitle: "Sair do Norte", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return m
    }

    @objc private func toggleVisibleAction() { toggleVisible() }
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
