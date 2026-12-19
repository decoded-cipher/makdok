import AppKit
import Testing
@testable import Makdok
@testable import MakdokCore

@Suite struct PauseTests {
    private func paused(after events: [PauseTracker.Event]) -> Bool {
        var tracker = PauseTracker()
        events.forEach { tracker.handle($0) }
        return tracker.isPaused
    }

    @Test func runsByDefault() { #expect(!paused(after: [])) }

    @Test func fullSleepAndWake() {
        #expect(paused(after: [.screenSlept, .systemWillSleep]))
        #expect(!paused(after: [.screenSlept, .systemWillSleep, .systemWoke(screenIsAsleep: true), .screenWoke]))
        #expect(!paused(after: [.screenSlept, .systemWillSleep, .screenWoke, .systemWoke(screenIsAsleep: false)]))
    }

    @Test func staysPausedWhenWakingInTheDark() {
        #expect(paused(after: [.systemWillSleep, .systemWoke(screenIsAsleep: true)]))
    }

    @Test func recoversFromAMissedScreenMessage() {
        #expect(!paused(after: [.screenSlept, .systemWillSleep, .systemWoke(screenIsAsleep: false)]))
    }

    @Test func userSwitchingIsSeparateFromSleep() {
        #expect(paused(after: [.userSwitchedOut, .screenSlept, .screenWoke]))
        #expect(!paused(after: [.userSwitchedOut, .userSwitchedIn]))
    }
}

@MainActor @Suite struct SleepWatcherTests {
    @Test func turnsSystemMessagesIntoOnePauseAndOneResume() {
        let center = NotificationCenter()
        var changes: [Bool] = []
        let watcher = SleepWatcher(center: center) { changes.append($0) }
        center.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.post(name: NSWorkspace.willSleepNotification, object: nil)
        #expect(changes == [true])
        center.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
        center.post(name: NSWorkspace.didWakeNotification, object: nil)
        #expect(changes == [true, false])
        withExtendedLifetime(watcher) {}
    }
}
