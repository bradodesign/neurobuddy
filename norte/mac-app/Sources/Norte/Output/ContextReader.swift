import AppKit
import ApplicationServices

/// Lê a app em primeiro plano e o título da janela ativa (ex: o separador do browser).
/// O título precisa da permissão de Acessibilidade; sem ela, o Norte usa só a app.
/// Nada disto é guardado: o título é usado no momento e esquecido.
enum ContextReader {
    struct Snapshot: Equatable {
        let bundleID: String?
        let appName: String
        let title: String
    }

    static var trusted: Bool { AXIsProcessTrusted() }

    /// Mostra o pedido do macOS (Definições → Privacidade → Acessibilidade).
    static func requestTrust() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func current(readTitle: Bool) -> Snapshot? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let name = app.localizedName ?? app.bundleIdentifier ?? "?"
        var title = ""
        if readTitle, trusted {
            let el = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(el, 0.5)   // app bloqueada não congela o Norte (padrão: ~6 s)
            var win: CFTypeRef?
            if AXUIElementCopyAttributeValue(el, kAXFocusedWindowAttribute as CFString, &win) == .success, let w = win {
                var t: CFTypeRef?
                // swiftlint:disable:next force_cast
                if AXUIElementCopyAttributeValue(w as! AXUIElement, kAXTitleAttribute as CFString, &t) == .success {
                    title = (t as? String) ?? ""
                }
            }
        }
        return Snapshot(bundleID: app.bundleIdentifier, appName: name, title: title)
    }
}
