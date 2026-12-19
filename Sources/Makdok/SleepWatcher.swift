import AppKit
import MakdokCore

/// Reports when the tray stops or starts being visible: screen off, Mac asleep
/// or another user's session in front.
@MainActor
final class SleepWatcher {
    private var tracker = PauseTracker()
    private let onChange: (_ isPaused: Bool) -> Void

    init(center: NotificationCenter = NSWorkspace.shared.notificationCenter, onChange: @escaping (_ isPaused: Bool) -> Void) {
        self.onChange = onChange
        observe(center, NSWorkspace.screensDidSleepNotification) { .screenSlept }
        observe(center, NSWorkspace.screensDidWakeNotification) { .screenWoke }
        observe(center, NSWorkspace.willSleepNotification) { .systemWillSleep }
        observe(center, NSWorkspace.didWakeNotification) {
            .systemWoke(screenIsAsleep: CGDisplayIsAsleep(CGMainDisplayID()) != 0)
        }
        observe(center, NSWorkspace.sessionDidResignActiveNotification) { .userSwitchedOut }
        observe(center, NSWorkspace.sessionDidBecomeActiveNotification) { .userSwitchedIn }
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, event: @escaping @Sendable () -> PauseTracker.Event) {
        center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.handle(event()) }
        }
    }

    private func handle(_ event: PauseTracker.Event) {
        let wasPaused = tracker.isPaused
        tracker.handle(event)
        if tracker.isPaused != wasPaused { onChange(tracker.isPaused) }
    }
}
