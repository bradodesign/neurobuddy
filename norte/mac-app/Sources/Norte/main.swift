import AppKit

// Norte — app de menu bar. Sem ícone no Dock. Tudo local.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
