import AppKit
import SwiftUI

/// Janela flutuante sem moldura: fica por cima de tudo, em todos os ecrãs/Spaces,
/// não rouba o foco da app onde estás, e pode ser arrastada.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }     // para poderes escrever nos campos
    override var canBecomeMain: Bool { false }
}

/// Aceita o primeiro clique mesmo quando o Norte não é a app ativa.
/// Avisa quando o SwiftUI muda o tamanho ideal do conteúdo (para a janela acompanhar).
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    var onIdealSizeChange: (() -> Void)?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func invalidateIntrinsicContentSize() {
        super.invalidateIntrinsicContentSize()
        DispatchQueue.main.async { [weak self] in self?.onIdealSizeChange?() }
    }
}

final class PanelController {
    enum Anchor {
        case bottomRight
        /// Pendurado na barra de menu, por baixo do ícone do Norte.
        case menuBar(MenuBar)
    }

    let panel: FloatingPanel
    private var host: FirstMouseHostingView<AnyView>?
    private let anchor: Anchor
    private var placed = false
    private let margin: CGFloat = 24
    private let rememberKey: String?
    private var moveObserver: NSObjectProtocol?

    /// remember: chave para lembrar onde a pessoa arrastou a janela (canto inferior direito).
    init<V: View>(root: V, anchor: Anchor, remember: String? = nil) {
        rememberKey = remember
        panel = FloatingPanel(contentRect: NSRect(x: 0, y: 0, width: 280, height: 200),
                              styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        self.anchor = anchor
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        if case .menuBar = anchor {   // preso à barra: não se arrasta, e a sombra não treme enquanto desce
            panel.isMovableByWindowBackground = false
            panel.hasShadow = false
        }
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        // Redimensionar a janela fora do ciclo de atualização do SwiftUI (evita layout reentrante).
        let host = FirstMouseHostingView(rootView: AnyView(root.reportSize { [weak self] size in
            DispatchQueue.main.async { self?.fit(size) }
        }))
        // O tamanho ideal vem do SwiftUI (.intrinsicContentSize); só fit() muda o tamanho da janela,
        // sempre a partir do canto inferior direito.
        host.sizingOptions = [.intrinsicContentSize]
        host.onIdealSizeChange = { [weak self] in self?.refit() }
        panel.contentView = host
        self.host = host

        if let key = remember {
            moveObserver = NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
                guard let self, self.placed else { return }
                let f = self.panel.frame
                UserDefaults.standard.set(NSStringFromPoint(NSPoint(x: f.maxX, y: f.minY)), forKey: key)
            }
        }
    }

    /// Ecrã onde está o rato (vários monitores).
    private var activeScreen: NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens.first
    }

    /// Ajusta a janela ao tamanho ideal atual do conteúdo (chamado sempre que o modelo muda).
    func refit() {
        guard let host else { return }
        host.layoutSubtreeIfNeeded()
        fit(host.fittingSize)
    }

    /// A janela acompanha o tamanho do conteúdo, mantendo o canto inferior direito no sítio.
    private func fit(_ size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        let size = CGSize(width: ceil(size.width), height: ceil(size.height))
        var f = panel.frame
        guard abs(f.width - size.width) > 0.5 || abs(f.height - size.height) > 0.5 || !placed else { return }
        let right = f.maxX, bottom = f.minY
        f.size = size
        if placed { f.origin = NSPoint(x: right - size.width, y: bottom) }
        panel.setFrame(f, display: true)
        panel.invalidateShadow()
        if !placed { place() } else if case .menuBar = anchor { place() }
    }

    func place() {
        guard let screen = activeScreen?.visibleFrame else { return }
        switch anchor {
        case .bottomRight:
            if let key = rememberKey, let s = UserDefaults.standard.string(forKey: key) {
                let p = NSPointFromString(s)
                if NSScreen.screens.contains(where: { NSPointInRect(NSPoint(x: p.x - 1, y: p.y + 1), $0.visibleFrame) }) {
                    panel.setFrameOrigin(NSPoint(x: p.x - panel.frame.width, y: p.y))
                    placed = true
                    return
                }
            }
            panel.setFrameOrigin(NSPoint(x: screen.maxX - panel.frame.width - margin, y: screen.minY + margin))
        case .menuBar(let bar):
            let w = panel.frame.width, icon = bar.frame
            let area = NSScreen.screens.first { s in icon.map { s.frame.intersects($0) } ?? false }?.visibleFrame ?? screen
            let x = min(max((icon?.midX ?? area.maxX) - w / 2, area.minX + 8), area.maxX - w - 8)
            panel.setFrameOrigin(NSPoint(x: x, y: area.maxY - panel.frame.height))
        }
        placed = true
    }

    func show() {
        refit()
        if case .menuBar = anchor { place() }   // fica sempre por baixo do ícone
        guard !panel.isVisible else { return }
        panel.orderFrontRegardless()
    }

    func hide() { if panel.isVisible { panel.orderOut(nil) } }

    /// Para escrever (configuração, Arranque, Fecho).
    func focus() {
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }
}
