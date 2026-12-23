import AppKit

/// Ícone da barra de menu. Clique: mostra/esconde o Norte. Clique direito: menu.
/// Os avisos aparecem aqui primeiro, como frase curta (ambiente).
final class MenuBar: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var ambientReset: DispatchWorkItem?

    var onClick: (() -> Void)?
    var menuProvider: (() -> NSMenu)?

    /// Texto ao lado do ícone: vazio, ou os minutos que faltam (" 27 min").
    var base = "" {
        didSet { if ambientReset == nil, oldValue != base { item.button?.title = base } }
    }

    /// Silenciado: o ícone fica esbatido.
    var dimmed = false {
        didSet { item.button?.appearsDisabled = dimmed }
    }

    override init() {
        super.init()
        if let url = Bundle.module.url(forResource: "menubar@2x", withExtension: "png", subdirectory: "icons"),
           let img = NSImage(contentsOf: url) {
            img.size = NSSize(width: 18, height: 18)
            img.isTemplate = true          // segue o modo claro/escuro da barra
            item.button?.image = img
            item.button?.imagePosition = .imageLeft
        } else {
            base = "◎"
        }
        item.button?.title = base
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    /// Onde está o ícone no ecrã, para pendurar o aviso por baixo.
    var frame: NSRect? { item.button?.window?.frame }

    @objc private func clicked() {
        let e = NSApp.currentEvent
        let wantsMenu = e?.type == .rightMouseUp || e?.modifierFlags.contains(.control) == true
        if wantsMenu, let menu = menuProvider?() {
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
        } else {
            onClick?()
        }
    }

    func showAmbient(_ short: String) {
        ambientReset?.cancel()
        item.button?.title = " \(short.prefix(28))"
        let w = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.ambientReset = nil
            self.item.button?.title = self.base
        }
        ambientReset = w
        DispatchQueue.main.asyncAfter(deadline: .now() + Core.shared.timing.ambient, execute: w)
    }
}
