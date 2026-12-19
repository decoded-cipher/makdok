import Foundation
import Testing
@testable import MakdokCore

/// Checks the real readings on the Mac running the tests.
@Suite struct LiveTests {
    @Test func everyReadingIsPlausible() async throws {
        let cpu = CPUSampler(), network = NetworkSampler()
        #expect(cpu.sample() == .warmingUp)
        #expect(network.sample(at: monotonicSeconds()) == .warmingUp)
        // macOS can repeat the same CPU counters for up to a second when several programs ask for them.
        try await Task.sleep(for: .milliseconds(1500))

        guard case .value(let busy) = cpu.sample() else { Issue.record("no CPU reading"); return }
        #expect((0...1).contains(busy))
        guard case .value(let speed) = network.sample(at: monotonicSeconds()) else { Issue.record("no network reading"); return }
        #expect(speed.download >= 0 && speed.upload >= 0)
        guard case .value(let memory) = MemorySampler().sample() else { Issue.record("no memory reading"); return }
        #expect((0.05...1).contains(memory.fraction))
        let disk = try #require(readDiskUsage())
        #expect((0.01...1).contains(disk.usedFraction))
    }
}
