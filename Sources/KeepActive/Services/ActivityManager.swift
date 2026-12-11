import ApplicationServices
import CoreGraphics
import Foundation
import IOKit.pwr_mgt

enum ActivityInterval: TimeInterval, CaseIterable, Identifiable {
    case thirtySeconds = 30
    case fortyFiveSeconds = 45
    case oneMinute = 60
    case twoMinutes = 120

    var id: TimeInterval { rawValue }

    var label: String {
        switch self {
        case .thirtySeconds: return "30 seg"
        case .fortyFiveSeconds: return "45 seg"
        case .oneMinute: return "60 seg"
        case .twoMinutes: return "120 seg"
        }
    }
}

@MainActor
final class ActivityManager: ObservableObject {
    private static let intervalKey = "activityIntervalSeconds"
    private static let pollInterval: TimeInterval = 2.0

    @Published private(set) var isActive: Bool = false
    @Published private(set) var currentIdleSeconds: TimeInterval = 0
    @Published private(set) var lastSimulationDate: Date?
    @Published private(set) var simulationCount: Int = 0
    @Published private(set) var hasPowerAssertion: Bool = false
    @Published var permissionMissing: Bool = false

    @Published var selectedInterval: ActivityInterval {
        didSet {
            UserDefaults.standard.set(selectedInterval.rawValue, forKey: Self.intervalKey)
        }
    }

    private let soundManager: SoundManager
    private let accessibilityManager: AccessibilityManager
    private var timer: Timer?
    private var assertionID: IOPMAssertionID = 0

    init(soundManager: SoundManager, accessibilityManager: AccessibilityManager) {
        self.soundManager = soundManager
        self.accessibilityManager = accessibilityManager

        let saved = UserDefaults.standard.double(forKey: Self.intervalKey)
        if let parsed = ActivityInterval(rawValue: saved) {
            self.selectedInterval = parsed
        } else {
            self.selectedInterval = .fortyFiveSeconds
        }

        self.currentIdleSeconds = Self.systemIdleSeconds()
    }

    func toggle() {
        if isActive {
            stop()
        } else {
            start()
        }
    }

    func start() {
        guard !isActive else { return }

        guard accessibilityManager.refreshStatus() else {
            permissionMissing = true
            accessibilityManager.requestPrompt()
            soundManager.play(.error)
            return
        }

        permissionMissing = false
        acquirePowerAssertion()
        isActive = true
        soundManager.play(.activate)
        refreshIdleTime()
        startTimer()
    }

    func stop() {
        guard isActive else { return }
        stopTimer()
        releasePowerAssertion()
        isActive = false
        soundManager.play(.deactivate)
    }

    func shutdown() {
        stopTimer()
        releasePowerAssertion()
        isActive = false
    }

    func refreshIdleTime() {
        currentIdleSeconds = Self.systemIdleSeconds()
        if accessibilityManager.refreshStatus() {
            permissionMissing = false
        }
    }

    private func startTimer() {
        stopTimer()
        let newTimer = Timer(timeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard isActive else { return }

        let idle = Self.systemIdleSeconds()
        currentIdleSeconds = idle

        guard idle >= selectedInterval.rawValue else { return }

        guard accessibilityManager.refreshStatus() else {
            permissionMissing = true
            stopTimer()
            releasePowerAssertion()
            isActive = false
            soundManager.play(.error)
            return
        }

        simulateMicroActivity()
    }

    private func simulateMicroActivity() {
        guard let currentPos = CGEvent(source: nil)?.location else { return }

        let mainBounds = CGDisplayBounds(CGMainDisplayID())
        let deltaX: CGFloat = (mainBounds.maxX - currentPos.x) < 2 ? -1 : 1
        let nudgedPos = CGPoint(x: currentPos.x + deltaX, y: currentPos.y)

        if let moveOut = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: nudgedPos,
            mouseButton: .left
        ) {
            moveOut.post(tap: .cghidEventTap)
        }

        if let moveBack = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: currentPos,
            mouseButton: .left
        ) {
            moveBack.post(tap: .cghidEventTap)
        }

        lastSimulationDate = Date()
        simulationCount += 1
        currentIdleSeconds = 0
    }

    private func acquirePowerAssertion() {
        guard !hasPowerAssertion else { return }
        let reason = "KeepActive mantiene la pantalla activa mientras está encendido" as CFString
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason,
            &assertionID
        )
        hasPowerAssertion = (result == kIOReturnSuccess)
    }

    private func releasePowerAssertion() {
        guard hasPowerAssertion else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = 0
        hasPowerAssertion = false
    }

    private static func systemIdleSeconds() -> TimeInterval {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .null)
    }
}
