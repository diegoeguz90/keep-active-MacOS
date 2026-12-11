import Foundation
import ServiceManagement

@MainActor
final class LaunchAtLoginManager: ObservableObject {
    @Published var isEnabled: Bool
    @Published var lastError: String?

    init() {
        self.isEnabled = SMAppService.mainApp.status == .enabled
    }

    func refreshStatus() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }

    func setEnabled(_ enabled: Bool) {
        lastError = nil
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
            isEnabled = SMAppService.mainApp.status == .enabled
        } catch {
            lastError = "Requiere ejecutar KeepActive.app desde el bundle."
            isEnabled = SMAppService.mainApp.status == .enabled
        }
    }
}
