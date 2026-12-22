import SwiftUI

/// Estilo UX Messy (uxmessy.com): fundo petróleo, baixo estímulo, texto branco quente.
/// Lilás = Norte: foco, progresso e a ação principal · Água = voz.
extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

enum Theme {
    static let bg = Color(hex: 0x0B191B)
    static let surface = Color(hex: 0x12262A)
    static let surface2 = Color(hex: 0x183036)
    static let track = Color(hex: 0x27403F)
    static let line = Color.white.opacity(0.08)
    static let ink = Color(hex: 0xF1EADF)
    static let muted = Color(hex: 0x9DB3A7)
    static let soft = Color(hex: 0xB9C2BC)
    static let focus = Color(hex: 0xB9B2F7)
    static let focusText = Color(hex: 0xB9B2F7)
    static let focusDeep = Color(hex: 0x1D2C3D)
    static let voice = Color(hex: 0x6FD6CB)
    static let brand = Color(hex: 0xB9B2F7)
    static let onBrand = Color(hex: 0x0B2227)
    static let other = Color(hex: 0x6B857E)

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
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(kind == .ghost ? Color.white.opacity(0.14) : Color.clear))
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

struct ChipStyle: ButtonStyle {
    let selected: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.mono(12))
            .foregroundColor(selected ? Theme.bg : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 28)
            .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Theme.ink : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(selected ? 0 : 0.14)))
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
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.12)))
            .onSubmit(onSubmit)
    }
}

struct Ring: View {
    let progress: Double
    let size: CGFloat
    let line: CGFloat
    var body: some View {
        ZStack {
            Circle().stroke(Theme.track, lineWidth: line)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(Theme.focus, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
    }
}

/// Barra de progresso dos objetivos: um segmento por objetivo.
struct Segments: View {
    let total: Int
    let done: Int
    var width: CGFloat = 72
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<max(total, 1), id: \.self) { i in
                Capsule().fill(i < done ? Theme.focus : Theme.track).frame(height: 4)
            }
        }
        .frame(width: width)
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
