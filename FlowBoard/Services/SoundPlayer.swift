import AVFoundation
import UIKit

/// Every sound in the app. The raw value is the file name (without `.wav`)
/// in `Resources/Sounds`. To add a sound: drop the file in that folder and add a case.
enum Sound: String, CaseIterable {
    case button1 = "button_1"
    case button2 = "button_2"
    case button3 = "button_03"
    case bootup = "bootup_1"
    case denied = "denied"
    case bootClick = "bootup_background_click"
    case complete3Tone = "complete 3 tone louder"

    /// Usage: `Sound.button1.play()`
    @MainActor
    func play() {
        SoundPlayer.shared.play(self)
    }
}

/// Loads every sound once and plays it on demand.
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    private var players: [Sound: AVAudioPlayer] = [:]

    // Background music: an intro that plays once, then a loop that repeats forever
    // underneath every other sound (each AVAudioPlayer mixes independently).
    private var musicIntro: AVAudioPlayer?
    private var musicLoop: AVAudioPlayer?
    private(set) var musicStarted = false

    private init() {
        // iOS can deactivate the audio session while the app is in the background
        // or after an interruption (a phone call, Siri, an alarm). If it's inactive,
        // the next `play()` re-activates it synchronously on the main thread, which
        // freezes the UI for a moment and logs the "UI unresponsiveness" warning.
        // Re-activate it ourselves, off the main thread, as soon as we're back.
        let center = NotificationCenter.default
        center.addObserver(forName: UIApplication.didBecomeActiveNotification,
                           object: nil, queue: nil) { _ in
            Self.activateSessionInBackground()
        }
        center.addObserver(forName: AVAudioSession.interruptionNotification,
                           object: nil, queue: nil) { note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            if raw == AVAudioSession.InterruptionType.ended.rawValue {
                Self.activateSessionInBackground()
            }
        }
    }

    nonisolated private static func activateSessionInBackground() {
        Task.detached(priority: .userInitiated) {
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    private var isPreloading = false

    /// Activating the audio session (which `prepareToPlay()` does implicitly) blocks,
    /// so all the setup and file loading happens off the main thread. The players are
    /// handed back to the main actor once they're ready.
    func preload() {
        guard players.isEmpty, !isPreloading else { return }
        isPreloading = true

        Task.detached(priority: .userInitiated) {
            let loaded = Self.loadAll()
            await MainActor.run {
                let shared = SoundPlayer.shared
                shared.players = loaded.players
                shared.musicIntro = loaded.musicIntro
                shared.musicLoop = loaded.musicLoop
                shared.isPreloading = false
            }
        }
    }

    /// Bundles the loaded players so they can cross from the background task to the main actor.
    private struct LoadedSounds: @unchecked Sendable {
        var players: [Sound: AVAudioPlayer] = [:]
        var musicIntro: AVAudioPlayer?
        var musicLoop: AVAudioPlayer?
    }

    /// Runs on a background thread.
    nonisolated private static func loadAll() -> LoadedSounds {
        // `.ambient` mixes with the user's music and respects the silent switch.
        // Change to `.playback` if sounds should play even when the phone is on silent.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient)
        try? session.setActive(true)

        var loaded = LoadedSounds()
        for sound in Sound.allCases {
            guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav") else {
                assertionFailure("Missing sound file: \(sound.rawValue).wav")
                continue
            }
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.prepareToPlay()
                loaded.players[sound] = player
            } catch {
                assertionFailure("Couldn't load \(sound.rawValue).wav: \(error)")
            }
        }

        loaded.musicIntro = loadPlayer("bootup_background_start")
        loaded.musicLoop = loadPlayer("bootup_background_loop")
        loaded.musicLoop?.numberOfLoops = -1 // -1 = repeat forever
        return loaded
    }

    /// Plays the boot intro, then the background loop forever.
    /// Safe to call more than once — it only starts the music the first time.
    func startBackgroundMusic() {
        guard !musicStarted, let intro = musicIntro, let loop = musicLoop else { return }
        musicStarted = true

        // Schedule the loop on the audio clock to begin the exact moment the
        // intro ends, so there's no gap between them.
        let now = intro.deviceCurrentTime
        intro.play(atTime: now + 0.05)
        loop.play(atTime: now + 0.05 + intro.duration)
    }

    nonisolated private static func loadPlayer(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
              let player = try? AVAudioPlayer(contentsOf: url) else {
            assertionFailure("Missing or unreadable sound file: \(name).wav")
            return nil
        }
        player.prepareToPlay()
        return player
    }

    func play(_ sound: Sound) {
        guard let player = players[sound] else { return }
        // Restart from the beginning so rapid taps each make a sound.
        player.currentTime = 0
        player.play()
    }
}
