import Foundation
import Testing
@testable import MakdokCore

@Suite(.serialized) struct MonitorTests {
    private final class Log: @unchecked Sendable {
        private let lock = NSLock()
        private var entries: [TrayText] = []
        func add(_ text: TrayText) { lock.withLock { entries.append(text) } }
        var all: [TrayText] { lock.withLock { entries } }
    }

    @Test func fillsEveryReadingThenPausesAndResumes() async throws {
        let log = Log()
        let monitor = Monitor(interval: 0.2) { log.add($0) }
        monitor.start()
        try await Task.sleep(for: .seconds(1.5))
        let text = try #require(log.all.last)
        for value in [text.upload, text.download, text.cpu, text.memory, text.disk] { #expect(value != "--") }

        monitor.stop()
        try await Task.sleep(for: .milliseconds(300))
        let countWhenStopped = log.all.count
        try await Task.sleep(for: .seconds(1))
        #expect(log.all.count == countWhenStopped)

        monitor.start()
        try await Task.sleep(for: .seconds(1.5))
        let afterResume = log.all.dropFirst(countWhenStopped)
        #expect(!afterResume.isEmpty)
        // Resuming must not blank the tray.
        #expect(afterResume.allSatisfy { $0.cpu != "--" && $0.upload != "--" })
    }

    @Test func reportsOnlyChanges() async throws {
        let log = Log()
        let monitor = Monitor(interval: 0.1) { log.add($0) }
        monitor.start()
        try await Task.sleep(for: .seconds(1))
        monitor.stop()
        let all = log.all
        #expect(zip(all, all.dropFirst()).allSatisfy { $0 != $1 })
    }
}
