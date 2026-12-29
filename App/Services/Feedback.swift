import UIKit
import AVFoundation

@MainActor
enum Haptics {
    static var enabled = UserDefaults.standard.object(forKey: "cc.haptics") as? Bool ?? true
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let note = UINotificationFeedbackGenerator()
    static func tap() { guard enabled else { return }; soft.impactOccurred(intensity: 0.7) }
    static func catchSoft() { guard enabled else { return }; light.impactOccurred(intensity: 0.8) }
    static func perfect() { guard enabled else { return }; medium.impactOccurred(intensity: 1.0) }
    static func hurt() { guard enabled else { return }; note.notificationOccurred(.error) }
    static func boom() { guard enabled else { return }; heavy.impactOccurred(intensity: 1.0) }
    static func success() { guard enabled else { return }; note.notificationOccurred(.success) }
}

/// Pooled sound effects + looping music. Ambient session: respects the silent switch and mixes with other audio.
@MainActor
enum Sound {
    static var sfxVolume: Float = UserDefaults.standard.object(forKey: "cc.sfx") as? Float ?? 0.9
    static var musicVolume: Float = UserDefaults.standard.object(forKey: "cc.music") as? Float ?? 0.55 {
        didSet { music?.volume = musicVolume * 0.6 }
    }
    private static var pools: [String: [AVAudioPlayer]] = [:]
    private static var next: [String: Int] = [:]
    private static var music: AVAudioPlayer?
    private static var configured = false
    static let names = ["catch1","catch2","catch3","catch4","catch5","catch6","catch7","catch8","rainbow","diamond","glow","heart","fly","rotten","bomb",
                        "miss","combo","perfect","tap","coin","gameover","win","whoosh","unlock"]

    static func setup() {
        guard !configured else { return }
        configured = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for n in names {
            guard let url = Bundle.main.url(forResource: n, withExtension: "wav") else { continue }
            let count = n.hasPrefix("catch") || n == "tap" ? 3 : 2
            pools[n] = (0..<count).compactMap { _ in
                let p = try? AVAudioPlayer(contentsOf: url); p?.prepareToPlay(); return p
            }
        }
        if let url = Bundle.main.url(forResource: "music", withExtension: "m4a") {
            music = try? AVAudioPlayer(contentsOf: url)
            music?.numberOfLoops = -1
            music?.volume = musicVolume * 0.6
            music?.prepareToPlay()
        }
    }

    static func play(_ name: String, volume: Float = 1) {
        guard sfxVolume > 0.01, let pool = pools[name], !pool.isEmpty else { return }
        let i = next[name, default: 0] % pool.count
        next[name] = i + 1
        let p = pool[i]
        p.volume = sfxVolume * volume
        p.currentTime = 0
        p.play()
    }

    static func startMusic() {
        guard let m = music, musicVolume > 0.01, !m.isPlaying else { return }
        m.play()
    }
    static func stopMusic() { music?.pause() }
    static func refreshMusic() { if musicVolume > 0.01 { startMusic() } else { stopMusic() } }
}
