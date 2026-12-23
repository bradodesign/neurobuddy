import AppKit
import SwiftUI

/// Estilo UX Messy (uxmessy.com): lilás com pontos e letras petróleo.
/// No modo escuro do Mac, o contrário: fundo petróleo e pontos em lilás.
extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

private func nsHex(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

enum Theme {
    /// Cor que segue o modo claro ou escuro do Mac.
    static func nsDuo(_ light: UInt32, _ dark: UInt32) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? nsHex(dark) : nsHex(light) }
    }
    static func duo(_ light: UInt32, _ dark: UInt32) -> Color { Color(nsColor: nsDuo(light, dark)) }
    static let nsBg = nsDuo(0xB9B2F7, 0x0B191B)

    static let bg = duo(0xB9B2F7, 0x0B191B)
    static let surface = duo(0xB9B2F7, 0x12262A)
    static let surface2 = duo(0xD3CEFB, 0x183036)
    static let press = duo(0xECE9FF, 0x2B5059)   // só o que se carrega usa este tom
    static let field = duo(0xF6F4FF, 0x0B1719)   // só onde se escreve
    static let track = duo(0xA39BEA, 0x27403F)
    static let line = ink.opacity(0.14)
    static let ink = duo(0x0B2227, 0xF1EADF)
    static let muted = duo(0x2F414D, 0x9DB3A7)
    static let soft = duo(0x24363C, 0xB9C2BC)
    static let focus = duo(0x0B2227, 0xB9B2F7)
    static let focusText = duo(0x0B2227, 0xB9B2F7)
    static let focusDeep = duo(0xD3CEFB, 0x183036)
    static let voice = duo(0x0B4F4B, 0x6FD6CB)
    static let brand = duo(0x0B2227, 0xB9B2F7)
    static let onBrand = duo(0xCFCAFB, 0x0B2227)
    static let dotOff = duo(0x8D86CC, 0x46625F)
    static let other = duo(0x5C5694, 0x6B857E)

    /// Tamanho de tudo: letras, botões e largura crescem juntos. A pessoa escolhe nas definições.
    static var scale: CGFloat = 1.2
    static func setScale(_ size: Int) { scale = size == 1 ? 1 : size == 3 ? 1.45 : 1.2 }
    static func s(_ v: CGFloat) -> CGFloat { (v * scale).rounded() }

    static func display(_ size: CGFloat) -> Font { .system(size: s(size), weight: .bold) }
    static func body(_ size: CGFloat = 13, _ weight: Font.Weight = .regular) -> Font { .system(size: s(size), weight: weight) }
    static func mono(_ size: CGFloat = 10, _ weight: Font.Weight = .regular) -> Font {
        .system(size: s(size), weight: weight, design: .monospaced)
    }
}

/// Etiqueta pequena, em minúsculas normais (mais fácil de ler).
struct Eyebrow: View {
    let text: String
    var color: Color = Theme.muted
    init(_ text: String, color: Color = Theme.muted) { self.text = text; self.color = color }
    var body: some View {
        Text(text).font(Theme.body(12, .medium)).foregroundColor(color)
    }
}

struct NorteButtonStyle: ButtonStyle {
    enum Kind { case primary, solid, ghost, quiet, soft }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(font)
            .foregroundColor(fg)
            .frame(maxWidth: .infinity, minHeight: Theme.s(kind == .quiet ? 26 : 34))
            .background(RoundedRectangle(cornerRadius: 12).fill(bg).opacity(configuration.isPressed ? 0.8 : 1))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(kind == .ghost ? Theme.ink.opacity(0.3) : Color.clear))
            .contentShape(Rectangle())
    }
    private var font: Font {
        switch kind {
        case .primary: return Theme.body(13, .semibold)
        case .solid, .soft: return Theme.body(13, .semibold)
        default: return Theme.body(13)
        }
    }
    private var fg: Color {
        switch kind {
        case .primary: return Theme.onBrand
        case .solid: return Theme.onBrand
        case .ghost, .soft: return Theme.ink
        case .quiet: return Theme.muted
        }
    }
    private var bg: Color {
        switch kind {
        case .primary: return Theme.brand
        case .solid: return Theme.brand
        case .soft: return Theme.press
        default: return Color.clear
        }
    }
}

extension View {
    func norte(_ kind: NorteButtonStyle.Kind) -> some View { buttonStyle(NorteButtonStyle(kind: kind)) }
    func muted(_ size: CGFloat = 12) -> some View { font(Theme.body(size)).foregroundColor(Theme.muted) }
}

/// Duas peças que se tocam, como os botões do uxmessy.com: o texto e, à direita, o símbolo.
struct CutButton: View {
    enum Symbol { case mark, arrow, check, mute, stop }
    let symbol: Symbol
    let title: String
    let soft: Bool      // mais calma, para ações secundárias
    let leading: Bool   // símbolo à esquerda
    let action: () -> Void
    @State private var hover = false

    init(symbol: Symbol, title: String, soft: Bool = false, leading: Bool = false, action: @escaping () -> Void) {
        self.symbol = symbol; self.title = title; self.soft = soft; self.leading = leading; self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                if leading { iconPiece }
                Text(title).font(Theme.body(13, .semibold))
                    .frame(maxWidth: .infinity, minHeight: Theme.s(38))
                    .background(piece)
                if !leading { iconPiece }
            }
            .background(piece.opacity(hover ? 1 : 0))   // ao passar o rato, o corte fecha
            .foregroundColor(soft ? Theme.ink : Theme.onBrand)
            .contentShape(Rectangle())
        }
        .buttonStyle(CutPress())
        .onHover { hover = $0 }
        .accessibilityLabel(title)
    }
    private var piece: some View { RoundedRectangle(cornerRadius: 12).fill(soft ? Theme.press : Theme.brand) }
    private var iconPiece: some View { icon.frame(width: Theme.s(38), height: Theme.s(38)).background(piece) }
    @ViewBuilder private var icon: some View {
        switch symbol {
        case .mark: NorteMark(size: Theme.s(22), color: Theme.onBrand)
        case .arrow: Image(systemName: "arrow.right").font(.system(size: Theme.s(13), weight: .bold))
        case .check: Image(systemName: "checkmark").font(.system(size: Theme.s(13), weight: .bold))
        case .mute: Image(systemName: "speaker.slash").font(.system(size: Theme.s(13), weight: .semibold))
        case .stop: Image(systemName: "stop.fill").font(.system(size: Theme.s(12), weight: .bold))
        }
    }
}

private struct CutPress: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(!enabled ? 0.45 : configuration.isPressed ? 0.8 : 1)
    }
}

struct ChipStyle: ButtonStyle {
    let selected: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.mono(12))
            .foregroundColor(selected ? Theme.bg : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: Theme.s(28))
            .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Theme.ink : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.ink.opacity(selected ? 0 : 0.14)))
            .contentShape(Rectangle())
    }
}

struct IconButton: View {
    let symbol: String
    let label: String
    var active = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: Theme.s(11), weight: .semibold))
                .foregroundColor(active ? Theme.ink : Theme.muted)
                .frame(width: Theme.s(28), height: Theme.s(28))
                .background(RoundedRectangle(cornerRadius: 8).fill(active ? Theme.track : Color.clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

struct Field: View {
    let placeholder: String
    @Binding var text: String
    var onSubmit: () -> Void = {}
    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(Theme.body(13))
            .foregroundColor(Theme.ink)
            .padding(.horizontal, 10)
            .frame(height: Theme.s(34))
            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.field))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.ink.opacity(0.4)))
            .onSubmit(onSubmit)
    }
}

/// Tempo em pontos: acendem um a um, a começar no norte. Não se mexe.
struct Ring: View {
    let progress: Double
    let size: CGFloat
    let line: CGFloat
    var color: Color = Theme.focus
    private var count: Int { size > 50 ? 30 : 12 }
    /// Começa cheio e apaga-se um a um, a partir do norte. O último só se apaga no fim.
    private var lit: Int { Int((progress * Double(count)).rounded(.up)) }
    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i >= count - lit ? color : Theme.dotOff)
                    .frame(width: line, height: line)
                    .offset(y: -(size - line) / 2)
                    .rotationEffect(.degrees(Double(i) * 360 / Double(count)))
            }
        }
        .frame(width: size, height: size)
    }
}

/// Círculos de pontos à volta, muito leves, só no foco. Parados.
struct DotWaves: View {
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let rings: [(radius: CGFloat, dot: CGFloat, opacity: Double)] = [(98, 1.4, 0.3), (126, 1.8, 0.24), (158, 2.2, 0.18)]
            for (radius, dot, opacity) in rings {
                let n = Int(Double(radius) * 2 * Double.pi / 11)
                for i in 0..<n {
                    let turn: Double = Double(i) / Double(n) * 2 * Double.pi
                    let dx: CGFloat = radius * CGFloat(sin(turn))
                    let dy: CGFloat = radius * CGFloat(cos(turn))
                    let box = CGRect(x: c.x + dx - dot, y: c.y - dy - dot, width: dot * 2, height: dot * 2)
                    ctx.fill(Path(ellipseIn: box), with: .color(Theme.ink.opacity(opacity)))
                }
            }
        }
        .frame(width: 320, height: 320)
        .mask(LinearGradient(stops: [.init(color: .black, location: 0.6), .init(color: .clear, location: 0.72)],
                             startPoint: .top, endPoint: .bottom))   // nunca por trás do texto
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A bússola de pontos do Norte, como no uxmessy.com.
struct NorteMark: View {
    var size: CGFloat = 20
    var color: Color = Theme.focus
    var body: some View {
        ZStack {
            Ring(progress: 1, size: size, line: size * 0.11, color: color)
            needle(up: true).fill(color)
            needle(up: false).fill(color.opacity(0.45))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
    private func needle(up: Bool) -> Path {
        let c = size / 2, h = size * 0.29, w = size * 0.09
        return Path { p in
            p.move(to: CGPoint(x: c, y: up ? c - h : c + h))
            p.addLine(to: CGPoint(x: c + w, y: c))
            p.addLine(to: CGPoint(x: c - w, y: c))
            p.closeSubpath()
        }
    }
}

/// Um número escrito em pontos, cinco por sete, como nos Cases do uxmessy.com.
struct DotNumber: View {
    let text: String
    var cell: CGFloat = 2.6
    private static let glyphs: [Character: String] = [
        "0": "01110 10001 10011 10101 11001 10001 01110",
        "1": "00100 01100 00100 00100 00100 00100 01110",
        "2": "01110 10001 00001 00110 01000 10000 11111",
        "3": "11110 00001 00001 01110 00001 00001 11110",
        "4": "00010 00110 01010 10010 11111 00010 00010",
        "5": "11111 10000 11110 00001 00001 10001 01110",
        "6": "00110 01000 10000 11110 10001 10001 01110",
        "7": "11111 00001 00010 00100 01000 01000 01000",
        "8": "01110 10001 10001 01110 10001 10001 01110",
        "9": "01110 10001 10001 01111 00001 00010 01100",
        "%": "11000 11001 00010 00100 01000 10011 00011",
        "h": "10000 10000 10110 11001 10001 10001 10001",
        "m": "00000 00000 11010 10101 10101 10101 10101",
        "/": "00001 00001 00010 00100 01000 10000 10000",
    ]
    var body: some View {
        Canvas { ctx, _ in
            for (k, ch) in text.enumerated() {
                let rows = (Self.glyphs[ch] ?? "").split(separator: " ")
                for (y, row) in rows.enumerated() {
                    for (x, on) in row.enumerated() where on == "1" {
                        let left: CGFloat = CGFloat(k * 6 + x) * cell
                        let top: CGFloat = CGFloat(y) * cell
                        let side: CGFloat = cell * 0.84
                        let box = CGRect(x: left, y: top, width: side, height: side)
                        ctx.fill(Path(ellipseIn: box), with: .color(Theme.ink))
                    }
                }
            }
        }
        .frame(width: CGFloat(max(1, text.count * 6 - 1)) * cell, height: 7 * cell)
        .accessibilityLabel(text)
    }
}

/// Progresso dos objetivos: um ponto por objetivo.
struct Segments: View {
    let total: Int
    let done: Int
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<max(total, 1), id: \.self) { i in
                Circle().fill(i < done ? Theme.focus : Theme.dotOff).frame(width: 8, height: 8)
            }
        }
    }
}

/// Mede o tamanho da vista (para a janela se ajustar ao conteúdo).
struct SizeKey: PreferenceKey {
    static var defaultValue: CGSize = .zero
    static func reduce(value: inout CGSize, nextValue: () -> CGSize) { value = nextValue() }
}

extension View {
    func reportSize(_ onChange: @escaping (CGSize) -> Void) -> some View {
        background(GeometryReader { g in Color.clear.preference(key: SizeKey.self, value: g.size) })
            .onPreferenceChange(SizeKey.self, perform: onChange)
    }
}
