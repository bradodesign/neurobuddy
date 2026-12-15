import Foundation

/// Tipos de frase (chaves de `phrases` no core.json).
enum Phrase: String {
    case drift, stuck, pause, end, morning, morningCarry, closePrompt, closed, closedEmpty, goalDone, allDone
}

/// Frases curtas e variadas (a mesma frase todos os dias irrita). Espelha extension/say.js.
enum Phrases {
    static func say(_ kind: Phrase, name: String, task: String = "", minutes: Int = 0) -> String {
        let list = Core.shared.phrases[kind.rawValue] ?? []
        return fill(list.randomElement() ?? "", name: name, task: task, minutes: minutes)
    }

    static func fill(_ template: String, name: String, task: String = "", minutes: Int = 0) -> String {
        var s = template
        if name.isEmpty {
            s = s.replacingOccurrences(of: ", {n}", with: "")
                .replacingOccurrences(of: "{n}, ", with: "")
                .replacingOccurrences(of: "{n}", with: "")
        }
        s = s.replacingOccurrences(of: "{n}", with: name)
            .replacingOccurrences(of: "{t}", with: task)
            .replacingOccurrences(of: "{m}", with: String(minutes))
        return s.prefix(1).uppercased() + s.dropFirst()
    }
}
