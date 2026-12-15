import AVFoundation
import AppKit
import CoreAudio

/// Voz do sistema, offline. Toca um som suave antes para não assustar.
final class Voice {
    private let synth = AVSpeechSynthesizer()

    static func ptVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("pt") }
    }

    func speak(_ text: String, voiceID: String?, volume: Float) {
        synth.stopSpeaking(at: .immediate)
        if let s = NSSound(named: NSSound.Name("Tink")) {
            s.volume = volume * 0.6
            s.play()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [synth = self.synth] in
            let u = AVSpeechUtterance(string: text)
            u.voice = voiceID.flatMap { AVSpeechSynthesisVoice(identifier: $0) }
                ?? AVSpeechSynthesisVoice(language: "pt-PT")
            u.volume = volume
            u.rate = AVSpeechUtteranceDefaultSpeechRate * 0.95
            synth.speak(u)
        }
    }
}

/// Contexto de áudio: só falamos se houver auscultadores e o microfone não estiver em uso (chamadas).
enum AudioContext {
    private static func defaultDevice(input: Bool) -> AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let s = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
        return s == noErr ? id : nil
    }

    static func micInUse() -> Bool {
        guard let d = defaultDevice(input: true) else { return false }
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let s = AudioObjectGetPropertyData(d, &addr, 0, nil, &size, &running)
        return s == noErr && running != 0
    }

    struct Output {
        let name: String
        let isBluetooth: Bool
        let isWiredHeadphones: Bool
    }

    /// Dispositivo de saída atual. Bluetooth pode ser fones ou coluna: o Norte pergunta na 1.ª vez.
    static func output() -> Output? {
        guard let d = defaultDevice(input: false) else { return nil }
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyTransportType,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(d, &addr, 0, nil, &size, &transport) == noErr else { return nil }

        var nameRef: Unmanaged<CFString>?
        var nsize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var naddr = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        var name = "Saída de áudio"
        if AudioObjectGetPropertyData(d, &naddr, 0, nil, &nsize, &nameRef) == noErr, let n = nameRef?.takeRetainedValue() {
            name = n as String
        }

        let bt = transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE
        var wired = false
        if transport == kAudioDeviceTransportTypeBuiltIn {
            var source: UInt32 = 0
            var ssize = UInt32(MemoryLayout<UInt32>.size)
            var saddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyDataSource,
                mScope: kAudioObjectPropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain)
            if AudioObjectGetPropertyData(d, &saddr, 0, nil, &ssize, &source) == noErr {
                let hdpn = "hdpn".utf8.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
                wired = source == hdpn
            }
        }
        return Output(name: name, isBluetooth: bt, isWiredHeadphones: wired)
    }
}
