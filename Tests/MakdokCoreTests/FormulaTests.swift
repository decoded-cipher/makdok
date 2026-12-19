import Testing
@testable import MakdokCore

@Suite struct CPUTests {
    @Test func countsEverythingButIdleAsBusy() {
        let old = CPUTicks(user: 100, system: 50, idle: 800, nice: 0)
        let new = CPUTicks(user: 120, system: 55, idle: 870, nice: 5)
        #expect(new.busyFraction(since: old) == 0.3)
    }

    @Test func survivesCounterWrap() {
        let old = CPUTicks(user: 10, system: 10, idle: .max - 49, nice: 0)
        let new = CPUTicks(user: 35, system: 35, idle: 0, nice: 0) // idle moved by 50
        #expect(new.busyFraction(since: old) == 0.5)
    }

    @Test func hasNoAnswerWhenNoTimePassed() {
        let ticks = CPUTicks(user: 1, system: 1, idle: 1, nice: 1)
        #expect(ticks.busyFraction(since: ticks) == nil)
    }
}

@Suite struct MemoryTests {
    @Test func leavesOutDroppablePages() {
        let pages = MemoryPages(active: 400, inactive: 300, speculative: 50, wired: 150, compressed: 100, purgeable: 40, fileBacked: 160)
        #expect(pages.used == 800)
    }

    @Test func neverUnderflows() {
        let pages = MemoryPages(active: 1, inactive: 0, speculative: 0, wired: 0, compressed: 0, purgeable: 5, fileBacked: 5)
        #expect(pages.used == 0)
    }
}

@Suite struct NetworkTests {
    private func counters(_ received: UInt64, _ sent: UInt64) -> ByteCounters { .init(received: received, sent: sent) }

    @Test func addsUpInterfaces() {
        let moved = bytesMoved(from: ["en0": counters(100, 10), "en7": counters(5, 5)],
                               to: ["en0": counters(300, 20), "en7": counters(6, 8)])
        #expect(moved == counters(201, 13))
    }

    @Test func ignoresAnInterfaceThatJustAppeared() {
        let moved = bytesMoved(from: ["en0": counters(100, 10)],
                               to: ["en0": counters(150, 10), "en7": counters(9_000_000_000, 9_000_000_000)])
        #expect(moved == counters(50, 0))
    }

    @Test func treatsAResetCounterAsNoTraffic() {
        let moved = bytesMoved(from: ["en0": counters(5_000, 10)], to: ["en0": counters(20, 30)])
        #expect(moved == counters(0, 20))
    }

    @Test func survivesAllInterfacesDisappearing() {
        #expect(bytesMoved(from: ["en0": counters(1, 1)], to: [:]) == counters(0, 0))
    }

    @Test(arguments: [("en0", true), ("en7", true), ("utun0", false), ("lo0", false), ("awdl0", false), ("bridge0", false)])
    func countsPhysicalInterfacesOnly(name: String, counted: Bool) {
        #expect(isPhysicalInterface(name) == counted)
    }
}

@Suite struct TemperatureTests {
    @Test func dropsImpossibleValues() {
        #expect(chipTemperature(from: [60, 70, -9199, 0, 400]) == ChipTemperature(average: 65, hottest: 70))
    }

    @Test func hasNoAnswerWithoutValidSensors() {
        #expect(chipTemperature(from: [-9199, 0]) == nil)
        #expect(chipTemperature(from: []) == nil)
    }
}

@Suite struct DiskTests {
    @Test func reportsUsedShare() {
        #expect(DiskUsage(freeBytes: 25, totalBytes: 100).usedFraction == 0.75)
        #expect(DiskUsage(freeBytes: 120, totalBytes: 100).usedFraction == 0)
        #expect(DiskUsage(freeBytes: 0, totalBytes: 0).usedFraction == 0)
    }
}

@Suite struct TimingTests {
    @Test func noticesGaps() {
        #expect(isGap(since: nil, now: 10, interval: 1))
        #expect(!isGap(since: 9, now: 10, interval: 1))
        #expect(!isGap(since: 5, now: 10, interval: 5))
        #expect(isGap(since: 5, now: 3600, interval: 1))
    }

    @Test func keepsOldValueOnlyWhileWarmingUp() {
        #expect(Reading.value(2).replacing(1) == 2)
        #expect(Reading<Int>.warmingUp.replacing(1) == 1)
        #expect(Reading<Int>.unavailable.replacing(1) == nil)
    }
}
