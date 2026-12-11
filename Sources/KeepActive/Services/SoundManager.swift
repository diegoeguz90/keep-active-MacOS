import AppKit
import Foundation

enum SoundEffect: String {
    case activate
    case deactivate
    case error

    var fallbackSystemSoundName: NSSound.Name {
        switch self {
        case .activate:
            return NSSound.Name("Glass")
        case .deactivate:
            return NSSound.Name("Pop")
        case .error:
            return NSSound.Name("Tink")
        }
    }
}

@MainActor
final class SoundManager: ObservableObject {
    private static let enabledKey = "soundEffectsEnabled"

    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
        }
    }

    init() {
        if UserDefaults.standard.object(forKey: Self.enabledKey) == nil {
            UserDefaults.standard.set(true, forKey: Self.enabledKey)
            self.isEnabled = true
        } else {
            self.isEnabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        }
    }

    func play(_ effect: SoundEffect) {
        guard isEnabled else { return }

        let mainSoundURL = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: effect.rawValue, withExtension: "wav")

        let resolvedURL: URL? = mainSoundURL ?? {
            guard !Bundle.main.bundlePath.hasSuffix(".app") else { return nil }
            return Bundle.module.url(forResource: effect.rawValue, withExtension: "wav", subdirectory: "Sounds")
                ?? Bundle.module.url(forResource: effect.rawValue, withExtension: "wav")
        }()

        if let url = resolvedURL, let sound = NSSound(contentsOf: url, byReference: true) {
            sound.volume = 0.65
            sound.play()
            return
        }

        if let systemSound = NSSound(named: effect.fallbackSystemSoundName) {
            systemSound.volume = 0.5
            systemSound.play()
        }
    }
}
