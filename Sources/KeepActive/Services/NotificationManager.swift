import AppKit
import Foundation
@preconcurrency import UserNotifications

enum NotificationEvent {
    case activated(intervalLabel: String)
    case deactivated
    case activitySimulated(intervalLabel: String)
    case breakEnded(duration: TimeInterval, simulations: Int)
    case permissionLost

    var identifier: String {
        switch self {
        case .activated, .deactivated:
            return "com.keepactive.notification.state"
        case .activitySimulated:
            return "com.keepactive.notification.activity"
        case .breakEnded:
            return "com.keepactive.notification.breakEnded"
        case .permissionLost:
            return "com.keepactive.notification.permission"
        }
    }

    var title: String {
        switch self {
        case .activated:
            return "KeepActive activado"
        case .deactivated:
            return "KeepActive pausado"
        case .activitySimulated:
            return "Sesión mantenida activa"
        case .breakEnded:
            return "Descanso finalizado"
        case .permissionLost:
            return "Permiso de Accesibilidad requerido"
        }
    }

    var body: String {
        switch self {
        case .activated(let intervalLabel):
            return "Manteniendo la sesión activa (umbral de inactividad: \(intervalLabel))."
        case .deactivated:
            return "La simulación de actividad y el bloqueo de reposo se han detenido."
        case .activitySimulated(let intervalLabel):
            return "Se simuló micro-actividad tras \(intervalLabel) de inactividad."
        case .breakEnded(let duration, let simulations):
            let formatted = Self.formatDuration(duration)
            let simLabel = simulations == 1 ? "simulación" : "simulaciones"
            return "KeepActive mantuvo tu sesión activa durante \(formatted) (\(simulations) \(simLabel))."
        case .permissionLost:
            return "KeepActive se ha pausado porque no tiene permiso de Accesibilidad."
        }
    }

    private static func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(1, Int(seconds.rounded()))
        if total < 60 {
            return "\(total) s"
        }
        let mins = total / 60
        let secs = total % 60
        if secs == 0 {
            return "\(mins) min"
        }
        return "\(mins)m \(secs)s"
    }
}

@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    private static let enabledKey = "notificationsEnabled"

    @Published var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            if isEnabled {
                requestAuthorizationIfNeeded()
            }
        }
    }

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private var isRunningInAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension == "app" && Bundle.main.bundleIdentifier != nil
    }

    override init() {
        if UserDefaults.standard.object(forKey: Self.enabledKey) == nil {
            UserDefaults.standard.set(true, forKey: Self.enabledKey)
            self.isEnabled = true
        } else {
            self.isEnabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        }
        super.init()
    }

    func configure() {
        guard isRunningInAppBundle else { return }
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        refreshStatus()
        if isEnabled {
            requestAuthorizationIfNeeded()
        }
    }

    func refreshStatus() {
        guard isRunningInAppBundle else { return }
        Task { @MainActor [weak self] in
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            self?.authorizationStatus = settings.authorizationStatus
        }
    }

    func requestAuthorizationIfNeeded() {
        guard isRunningInAppBundle else { return }
        Task { @MainActor [weak self] in
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            self?.authorizationStatus = settings.authorizationStatus
            guard settings.authorizationStatus == .notDetermined else { return }

            let granted = (try? await center.requestAuthorization(options: [.alert])) ?? false
            self?.authorizationStatus = granted ? .authorized : .denied
        }
    }

    func notify(_ event: NotificationEvent) {
        guard isEnabled, isRunningInAppBundle else { return }

        Task { @MainActor [weak self] in
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            let status = settings.authorizationStatus
            self?.authorizationStatus = status
            guard status == .authorized || status == .provisional else { return }

            let content = UNMutableNotificationContent()
            content.title = event.title
            content.body = event.body

            let request = UNNotificationRequest(
                identifier: event.identifier,
                content: content,
                trigger: nil
            )
            try? await center.add(request)
        }
    }

    func openSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list])
    }
}
