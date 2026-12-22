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

    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .bold) }
    static func body(_ size: CGFloat = 13, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight) }
    static func mono(_ size: CGFloat = 10, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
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
    enum Kind { case primary, solid, ghost, quiet }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(font)
            .foregroundColor(fg)
            .frame(maxWidth: .infinity, minHeight: kind == .quiet ? 26 : 34)
            .background(RoundedRectangle(cornerRadius: 12).fill(bg).opacity(configuration.isPressed ? 0.8 : 1))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(kind == .ghost ? Theme.ink.opacity(0.3) : Color.clear))
            .contentShape(Rectangle())
    }
    private var font: Font {
        switch kind {
        case .primary: return Theme.body(13, .semibold)
        case .solid: return Theme.body(13, .semibold)
        default: return Theme.body(13)
        }
    }
    private var fg: Color {
        switch kind {
        case .primary: return Theme.onBrand
        case .solid: return Theme.onBrand
        case .ghost: return Theme.ink
        case .quiet: return Theme.muted
        }
    }
    private var bg: Color {
        switch kind {
        case .primary: return Theme.brand
        case .solid: return Theme.brand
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
    enum Symbol { case mark, arrow, check }
    let symbol: Symbol
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 0) {
                Text(title).font(Theme.body(13, .semibold))
                    .padding(.leading, 38)
                    .frame(maxWidth: .infinity, minHeight: 38)
                    .background(piece)
                icon.frame(width: 38, height: 38).background(piece)
            }
            .foregroundColor(Theme.onBrand)
            .contentShape(Rectangle())
        }
        .buttonStyle(CutPress())
        .accessibilityLabel(title)
    }
    private var piece: some View { RoundedRectangle(cornerRadius: 12).fill(Theme.brand) }
    @ViewBuilder private var icon: some View {
        switch symbol {
        case .mark: NorteMark(size: 22, color: Theme.onBrand)
        case .arrow: Image(systemName: "arrow.right").font(.system(size: 13, weight: .bold))
        case .check: Image(systemName: "checkmark").font(.system(size: 13, weight: .bold))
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
            .frame(maxWidth: .infinity, minHeight: 28)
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
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(active ? Theme.ink : Theme.muted)
                .frame(width: 28, height: 28)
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
            .frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 8).fill(Theme.surface2))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.ink.opacity(0.12)))
            .onSubmit(onSubmit)
    }
}

/// Tempo em pontos: acendem um a um, a começar no norte. Não se mexe.
struct Ring: View {
    let progress: Double
    let size: CGFloat
    let line: CGFloat
    var color: Color = Theme.focus
    private var count: Int { size > 50 ? 24 : 12 }
    var body: some View {
        ZStack {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(Double(i) < progress * Double(count) ? color : Theme.dotOff)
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
            for (radius, dot, opacity) in [(92.0, 1.4, 0.3), (120.0, 1.8, 0.24), (152.0, 2.2, 0.18)] {
                let n = Int(2 * Double.pi * radius / 11)
                for i in 0..<n {
                    let a = Double(i) / Double(n) * 2 * Double.pi
                    let box = CGRect(x: c.x + radius * sin(a) - dot, y: c.y - radius * cos(a) - dot, width: dot * 2, height: dot * 2)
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
