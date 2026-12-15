import Foundation

/// Motor de contexto: "o que está à frente tem a ver com o que disseste que ias fazer?"
/// Compara o título da janela (ex: "NeuroBuddy Norte Benchmarking – Claude") com a tarefa e os objetivos.
/// Espelha extension/context.js, testado em Node (tests/context.test.mjs e tests/journeys.test.mjs).
enum ContextEngine {
    static let stop: Set<String> = Set("""
    a o as os um uma uns umas de do da dos das em no na nos nas por para com sem que e ou se ao aos
    the and for with from this that into your you are not new tab untitled sem titulo novo separador
    google chrome safari arc firefox edge brave opera figma claude chatgpt notion slack docs sheets slides
    microsoft word excel powerpoint keynote pages numbers finder preview pre visualizacao mail gmail
    home inicio pagina page app web www com http https html pdf png jpg file ficheiro arquivo
    """.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init))

    static let distractionWords: Set<String> = [
        "youtube", "netflix", "instagram", "tiktok", "reddit", "twitch", "facebook", "twitter",
        "primevideo", "hbo", "disney", "9gag",
    ]

    static let threshold = 0.3
    private static let stemLength = 5

    static func normalize(_ s: String) -> String {
        let folded = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_PT")).lowercased()
        let mapped = folded.unicodeScalars.map { (c: Unicode.Scalar) -> Character in
            ((c >= "a" && c <= "z") || (c >= "0" && c <= "9")) ? Character(c) : " "
        }
        return String(mapped).split(separator: " ").joined(separator: " ")
    }

    static func tokens(_ s: String) -> [String] {
        var seen = Set<String>(), out: [String] = []
        for w in normalize(s).split(separator: " ").map(String.init) where w.count >= 3 && !stop.contains(w) {
            if seen.insert(w).inserted { out.append(w) }
        }
        return out
    }

    private static func stem(_ w: String) -> String { String(w.prefix(stemLength)) }

    /// 0...1. Uma palavra longa (≥ 6 letras) que coincida conta logo.
    static func relevance(_ theme: [String], _ title: String) -> Double {
        guard !theme.isEmpty, !title.isEmpty else { return 0 }
        let t = Set(tokens(title).map(stem))
        let hits = theme.filter { t.contains(stem($0)) }
        guard !hits.isEmpty else { return 0 }
        let strong = hits.contains { $0.count >= 6 }
        return max(Double(hits.count) / Double(min(theme.count, 3)), strong ? 1 : 0)
    }
}

struct WorkContext {
    let task: String
    let taskTokens: [String]
    let goals: [(text: String, tokens: [String])]
    var anchors: Set<String>

    init(task: String, goals: [String], anchors: Set<String> = []) {
        self.task = task
        taskTokens = ContextEngine.tokens(task)
        self.goals = goals.map { ($0, ContextEngine.tokens($0)) }
        self.anchors = anchors
    }

    var theme: [String] { Array(Set(taskTokens).union(anchors)) }

    /// "Faz parte da tarefa": junta as palavras deste título (máx. 40, nunca de distração).
    mutating func learn(_ title: String) {
        for w in ContextEngine.tokens(title) where anchors.count < 40 && !ContextEngine.distractionWords.contains(w) {
            anchors.insert(w)
        }
    }

    private func isTask(_ text: String) -> Bool { ContextEngine.normalize(text) == ContextEngine.normalize(task) }

    func classify(appClass: AppClass, title: String) -> Moment {
        let score = task.isEmpty ? 0 : ContextEngine.relevance(theme, title)
        if score >= ContextEngine.threshold { return .task }

        var best = -1, bestScore = 0.0
        for (i, g) in goals.enumerated() where !isTask(g.text) {
            let s = ContextEngine.relevance(g.tokens, title)
            if s > bestScore { best = i; bestScore = s }
        }
        if bestScore >= ContextEngine.threshold { return .goal(best) }

        if appClass == .distraction || ContextEngine.tokens(title).contains(where: { ContextEngine.distractionWords.contains($0) }) {
            return .distraction
        }
        return appClass == .work ? .work : .unknown
    }

    /// Índice do objetivo a que este título pertence (para o tempo do dia), ou nil.
    func goalFor(title: String) -> Int? {
        var best = -1, bestScore = 0.0
        for (i, g) in goals.enumerated() {
            let theme = isTask(g.text) ? self.theme : g.tokens
            let s = ContextEngine.relevance(theme, title)
            if s > bestScore { best = i; bestScore = s }
        }
        return bestScore >= ContextEngine.threshold ? best : nil
    }
}

enum Moment: Equatable {
    case task, goal(Int), distraction, work, unknown

    var engineClass: AppClass {
        switch self {
        case .distraction: return .distraction
        case .unknown: return .depends
        default: return .work
        }
    }
    var goalIndex: Int? { if case .goal(let i) = self { return i }; return nil }
}

/// Quanto tempo seguido no mesmo objetivo; dispara uma vez por objetivo.
struct GoalWatcher {
    private var goal: Int?
    private var since = Date()
    private var fired = Set<Int>()

    mutating func watch(_ m: Moment, now: Date, after: TimeInterval) -> Int? {
        let g = m.goalIndex
        if g != goal { goal = g; since = now; return nil }
        guard let current = g, !fired.contains(current) else { return nil }
        if now.timeIntervalSince(since) >= after { fired.insert(current); return current }
        return nil
    }

    mutating func reset() { self = GoalWatcher() }
}

/// Tempo do dia por objetivo e "outros" por app. Só segundos, nunca títulos. Apaga-se no dia seguinte.
struct TimeLedger: Codable {
    var date: String
    var goals: [Int: Double] = [:]
    var other: [String: Double] = [:]

    private static let key = "norte.ledger"

    static func load(today: String) -> TimeLedger {
        if let d = UserDefaults.standard.data(forKey: key),
           let l = try? JSONDecoder().decode(TimeLedger.self, from: d), l.date == today { return l }
        return TimeLedger(date: today)
    }

    func save() {
        if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.key) }
    }

    mutating func add(goal: Int?, app: String, seconds: Double) {
        if let g = goal { goals[g, default: 0] += seconds } else { other[app, default: 0] += seconds }
    }

    func minutes(goal i: Int) -> Int { Int(((goals[i] ?? 0) / 60).rounded()) }

    var topOthers: [(app: String, minutes: Int)] {
        other.map { ($0.key, Int(($0.value / 60).rounded())) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .prefix(3).map { (app: $0.0, minutes: $0.1) }
    }

    var onGoalsPct: Int {
        let g = goals.values.reduce(0, +), o = other.values.reduce(0, +)
        return g + o > 0 ? Int((100 * g / (g + o)).rounded()) : 0
    }
}
