import AVFoundation

/// Every sound in the app. The raw value is the file name (without `.wav`)
/// in `Resources/Sounds`. To add a sound: drop the file in that folder and add a case.
enum Sound: String, CaseIterable {
    case button1 = "button_1"
    case button2 = "button_2"
    case bootup = "bootup_1"
    case denied = "denied"
    case bootClick = "bootup_background_click"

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

    private init() {}

    func preload() {
        guard players.isEmpty else { return }

        // `.ambient` mixes with the user's music and respects the silent switch.
        // Change to `.playback` if sounds should play even when the phone is on silent.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)

        for sound in Sound.allCases {
            guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav") else {
                assertionFailure("Missing sound file: \(sound.rawValue).wav")
                continue
            }
            do {
                let player = try AVAudioPlayer(contentsOf: url)
                player.prepareToPlay()
                players[sound] = player
            } catch {
                assertionFailure("Couldn't load \(sound.rawValue).wav: \(error)")
            }
        }

        musicIntro = Self.loadPlayer("bootup_background_start")
        musicLoop = Self.loadPlayer("bootup_background_loop")
        musicLoop?.numberOfLoops = -1 // -1 = repeat forever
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

    private static func loadPlayer(_ name: String) -> AVAudioPlayer? {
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
