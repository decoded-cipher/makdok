import AppKit
import Testing
@testable import Makdok

/// Runs the real app delegate, so a tray item appears for a moment.
@MainActor @Suite struct MenuTests {
    @Test func menuShowsDetailsAndRemembersRefreshRate() async throws {
        _ = NSApplication.shared
        let saved = Settings.refreshSeconds
        let delegate = AppDelegate()
        defer {
            Settings.refreshSeconds = saved
            NSStatusBar.system.removeStatusItem(delegate.statusItem)
        }
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
        let menu = try #require(delegate.statusItem.menu)
        try await Task.sleep(for: .seconds(1.5))
        delegate.menuWillOpen(menu)
        try await Task.sleep(for: .milliseconds(500))

        let titles = menu.items.map(\.title)
        #expect(titles[0].hasPrefix("Memory: ") && titles[0].contains(" of ") && !titles[0].contains("--"))
        #expect(titles[1].hasPrefix("Disk: ") && titles[1].hasSuffix(" free") && !titles[1].contains("--"))
        #expect(titles[2].hasPrefix("Hottest chip sensor: "))
        #expect(titles.suffix(2) == ["Open Activity Monitor", "Quit Makdok"])
        print("MENU:", titles.joined(separator: " | "))

        let refresh = try #require(menu.items.first { $0.title == "Refresh Every" }?.submenu)
        #expect(refresh.items.map(\.tag) == [1, 2, 5])
        let twoSeconds = refresh.items[1]
        NSApp.sendAction(try #require(twoSeconds.action), to: twoSeconds.target, from: twoSeconds)
        #expect(Settings.refreshSeconds == 2)
        delegate.menuWillOpen(menu)
        #expect(refresh.items.map(\.state) == [.off, .on, .off])
    }
}
