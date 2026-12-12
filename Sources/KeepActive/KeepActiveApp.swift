import AppKit
import Combine
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let soundManager = SoundManager()
    private let accessibilityManager = AccessibilityManager()
    private let launchAtLoginManager = LaunchAtLoginManager()
    private let notificationManager = NotificationManager()
    private lazy var activityManager = ActivityManager(
        soundManager: soundManager,
        accessibilityManager: accessibilityManager,
        notificationManager: notificationManager
    )

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        notificationManager.configure()
        setupStatusItem()
        setupPopover()
        observeActivityState()
    }

    func applicationWillTerminate(_ notification: Notification) {
        activityManager.shutdown()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(togglePopover(_:))
            updateStatusIcon(isActive: activityManager.isActive, button: button)
        }
        statusItem = item
    }

    private func setupPopover() {
        let rootView = MenuBarPopoverView(
            activityManager: activityManager,
            soundManager: soundManager,
            accessibilityManager: accessibilityManager,
            launchAtLoginManager: launchAtLoginManager,
            notificationManager: notificationManager
        )

        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = [.preferredContentSize]

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = hostingController
        self.popover = popover
    }

    private func observeActivityState() {
        activityManager.$isActive
            .receive(on: RunLoop.main)
            .sink { [weak self] isActive in
                guard let self, let button = self.statusItem?.button else { return }
                self.updateStatusIcon(isActive: isActive, button: button)
            }
            .store(in: &cancellables)
    }

    private func updateStatusIcon(isActive: Bool, button: NSStatusBarButton) {
        let symbolName = isActive ? "bolt.circle.fill" : "bolt.circle"
        let description = isActive ? "KeepActive activo" : "KeepActive pausado"
        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: description) {
            image.isTemplate = true
            button.image = image
        }
        button.toolTip = description
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(sender)
            return
        }

        accessibilityManager.refreshStatus()
        launchAtLoginManager.refreshStatus()
        notificationManager.refreshStatus()
        activityManager.refreshIdleTime()

        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
    }
}
