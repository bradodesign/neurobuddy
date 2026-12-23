import SwiftUI

/// Escolher uma opção: peças que se tocam. A escolhida fica cheia; as outras têm o tom do que se carrega.
struct Choice<Value: Hashable>: View {
    struct Option {
        let value: Value
        let text: String
        let symbol: String?
        init(_ value: Value, _ text: String, symbol: String? = nil) { self.value = value; self.text = text; self.symbol = symbol }
    }
    let label: String
    let options: [Option]
    @Binding var value: Value

    init(_ label: String, _ options: [Option], _ value: Binding<Value>) {
        self.label = label; self.options = options; self._value = value
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options.indices, id: \.self) { i in
                let o = options[i], on = o.value == value
                Button { value = o.value } label: {
                    HStack(spacing: 6) {
                        if let s = o.symbol { Image(systemName: s).font(.system(size: Theme.s(12), weight: .semibold)) }
                        Text(o.text).font(Theme.body(13, .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .foregroundColor(on ? Theme.onBrand : Theme.ink)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, minHeight: Theme.s(34))
                    .background(RoundedRectangle(cornerRadius: 12).fill(on ? Theme.brand : Theme.press))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

/// Ligar e desligar, com as cores do Norte.
struct NorteSwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 12) {
                configuration.label.multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule().fill(configuration.isOn ? Theme.brand : Theme.press)
                    Capsule().stroke(Theme.ink.opacity(configuration.isOn ? 0 : 0.5))
                    Circle().fill(configuration.isOn ? Theme.onBrand : Theme.ink).padding(Theme.s(4))
                }
                .frame(width: Theme.s(42), height: Theme.s(24))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch) }
    }
}

/// Uma hora, com menos e mais.
struct HourStepper: View {
    let label: String
    @Binding var hour: Int
    let range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 0) {
            step("minus", "Earlier", -1)
            Text("\(hour):00").font(Theme.body(14, .semibold))
                .frame(maxWidth: .infinity, minHeight: Theme.s(34))
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.field))
            step("plus", "Later", 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(hour):00")
        .accessibilityAdjustableAction { d in
            switch d {
            case .increment: change(1)
            case .decrement: change(-1)
            @unknown default: break
            }
        }
    }
    private func change(_ d: Int) { hour = min(range.upperBound, max(range.lowerBound, hour + d)) }
    private func step(_ symbol: String, _ name: String, _ d: Int) -> some View {
        Button { change(d) } label: {
            Image(systemName: symbol).font(.system(size: Theme.s(12), weight: .bold))
                .foregroundColor(Theme.ink)
                .frame(width: Theme.s(44), height: Theme.s(34))
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.press))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(name)
    }
}
