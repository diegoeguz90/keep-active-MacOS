import AppKit
import ApplicationServices
import Foundation

@MainActor
final class AccessibilityManager: ObservableObject {
    @Published private(set) var isTrusted: Bool

    init() {
        self.isTrusted = AXIsProcessTrusted()
    }

    @discardableResult
    func refreshStatus() -> Bool {
        let trusted = AXIsProcessTrusted()
        if trusted != isTrusted {
            isTrusted = trusted
        }
        return trusted
    }

    func requestPrompt() {
        let key = "AXTrustedCheckOptionPrompt" as CFString
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        refreshStatus()
    }

    func openSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
