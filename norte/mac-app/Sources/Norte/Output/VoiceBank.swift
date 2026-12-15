import AVFoundation
import AppKit

/// Vozes gravadas (VoiceStudio) em Resources/voice, descritas no manifest.json.
/// Escolhe sem repetir: "saco baralhado" por tipo (espelha extension/voice.js).
final class VoiceBank {
    private struct Clip: Decodable { let file: String }
    private struct Manifest: Decodable { let kinds: [String: [Clip]] }

    private let base: URL?
    private var clips: [String: [Clip]] = [:]
    private var bags: [String: [Int]] = [:]
    private var last: [String: Int] = [:]
    private var player: AVAudioPlayer?

    init() {
        base = Bundle.module.url(forResource: "voice", withExtension: nil)
        if let b = base,
           let d = try? Data(contentsOf: b.appendingPathComponent("manifest.json")),
           let m = try? JSONDecoder().decode(Manifest.self, from: d) {
            clips = m.kinds
        }
    }

    func has(_ kind: String) -> Bool { !(clips[kind] ?? []).isEmpty }

    private func nextIndex(_ kind: String, count: Int) -> Int {
        var bag = (bags[kind] ?? []).filter { $0 < count }
        if bag.isEmpty {
            bag = Array(0..<count).shuffled()
            if count > 1, bag.first == last[kind] { bag.append(bag.removeFirst()) }
        }
        let i = bag.removeFirst()
        bags[kind] = bag
        last[kind] = i
        return i
    }

    /// Toca um clip do tipo pedido. Devolve false se não houver clips (usa-se a voz do sistema).
    @discardableResult
    func play(_ kind: String, volume: Float) -> Bool {
        guard let base, let list = clips[kind], !list.isEmpty else { return false }
        let url = base.appendingPathComponent(list[nextIndex(kind, count: list.count)].file)
        guard let p = try? AVAudioPlayer(contentsOf: url) else { return false }
        player?.stop()
        if let s = NSSound(named: NSSound.Name("Tink")) {   // aviso suave antes, para não assustar
            s.volume = volume * 0.5
            s.play()
        }
        p.volume = volume
        player = p
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { p.play() }
        return true
    }
}
