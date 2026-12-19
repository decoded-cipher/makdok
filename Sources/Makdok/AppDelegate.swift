import AppKit
import MakdokCore
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: TrayView.width)
    private let trayView = TrayView()
    private var monitor: Monitor!
    private var sleepWatcher: SleepWatcher?

    private let memoryItem = NSMenuItem.information()
    private let diskItem = NSMenuItem.information()
    private let chipItem = NSMenuItem.information()
    private let batteryItem = NSMenuItem.information()
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
    private var refreshItems: [NSMenuItem] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let button = statusItem.button {
            trayView.frame = button.bounds
            trayView.autoresizingMask = [.width, .height]
            button.addSubview(trayView)
        }
        statusItem.menu = makeMenu()

        monitor = Monitor(interval: Double(Settings.refreshSeconds)) { [weak self] text in
            DispatchQueue.main.async { self?.trayView.text = text }
        }
        monitor.start()
        sleepWatcher = SleepWatcher { [weak self] isPaused in
            isPaused ? self?.monitor.stop() : self?.monitor.start()
        }
    }

    // MARK: - Menu

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        [memoryItem, diskItem, chipItem, batteryItem].forEach(menu.addItem)
        menu.addItem(.separator())

        let refreshMenu = NSMenu()
        for seconds in Settings.refreshChoices {
            let title = seconds == 1 ? "1 Second" : "\(seconds) Seconds"
            let item = NSMenuItem(title: title, action: #selector(changeRefresh), keyEquivalent: "")
            item.target = self
            item.tag = seconds
            refreshMenu.addItem(item)
            refreshItems.append(item)
        }
        let refreshItem = NSMenuItem(title: "Refresh Every", action: nil, keyEquivalent: "")
        refreshItem.submenu = refreshMenu
        menu.addItem(refreshItem)

        loginItem.target = self
        menu.addItem(loginItem)
        menu.addItem(.separator())

        let activityItem = NSMenuItem(title: "Open Activity Monitor", action: #selector(openActivityMonitor), keyEquivalent: "")
        activityItem.target = self
        menu.addItem(activityItem)
        menu.addItem(NSMenuItem(title: "Quit Makdok", action: #selector(NSApplication.terminate), keyEquivalent: "q"))
        return menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        guard menu === statusItem.menu else { return }
        for item in refreshItems { item.state = item.tag == Settings.refreshSeconds ? .on : .off }
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        monitor.fetchDetails { [weak self] details in
            DispatchQueue.main.async { self?.show(details) }
        }
    }

    private func show(_ details: Details) {
        memoryItem.title = "Memory: " + bytes(details.memoryUsedBytes, .memory) + " of " + bytes(details.memoryTotalBytes, .memory)
        diskItem.title = "Disk: " + bytes(details.diskFreeBytes, .file) + " free"
        chipItem.title = "Hottest chip sensor: " + celsius(details.hottestChipSensor)
        batteryItem.title = "Battery: " + celsius(details.batteryTemperature)
        batteryItem.isHidden = details.batteryTemperature == nil
    }

    private func bytes(_ value: Double?, _ style: ByteCountFormatter.CountStyle) -> String {
        value.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: style) } ?? "--"
    }

    private func celsius(_ value: Double?) -> String {
        value.map { "\(Int($0.rounded()))°C" } ?? "--"
    }

    @objc private func changeRefresh(_ sender: NSMenuItem) {
        Settings.refreshSeconds = sender.tag
        monitor.setInterval(Double(sender.tag))
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            showLoginProblem(error.localizedDescription)
            return
        }
        // macOS can ask the user to approve the app first.
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }

    private func showLoginProblem(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Launch at Login could not be changed"
        alert.informativeText = message
        NSApp.activate()
        alert.runModal()
    }

    @objc private func openActivityMonitor() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor") else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }
}

private extension NSMenuItem {
    /// A line of text that can't be clicked.
    static func information() -> NSMenuItem {
        let item = NSMenuItem(title: "--", action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
