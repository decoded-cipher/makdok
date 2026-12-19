import Foundation

/// Extra numbers for the menu.
public struct Details: Equatable, Sendable {
    public var memoryUsedBytes: Double?
    public var memoryTotalBytes: Double?
    public var diskFreeBytes: Double?
    public var hottestChipSensor: Double?
    public var batteryTemperature: Double?
}

/// Takes the readings on a timer and reports the tray text when it changes.
///
/// All mutable state is confined to `queue`, which is what makes the
/// unchecked Sendable conformance safe.
public final class Monitor: @unchecked Sendable {
    static let temperatureInterval = 5.0
    static let diskInterval = 300.0

    private let queue = DispatchQueue(label: "makdok.readings", qos: .utility)
    private let diskQueue = DispatchQueue(label: "makdok.disk", qos: .utility)
    private let onChange: @Sendable (TrayText) -> Void

    private let cpuSampler = CPUSampler()
    private let memorySampler = MemorySampler()
    private let networkSampler = NetworkSampler()
    private let temperatureSampler = TemperatureSampler()

    private var timer: DispatchSourceTimer?
    private var interval: Double
    private var lastTick: Double?
    private var nextTemperature = 0.0
    private var nextDisk = 0.0
    private var diskCheckRunning = false

    private var cpu: Double?
    private var memory: MemoryUsage?
    private var network: NetworkSpeed?
    private var disk: DiskUsage?
    private var temperature: ChipTemperature?
    private var lastReported: TrayText?

    /// - Parameter onChange: called on a background queue, only when the text changes.
    public init(interval: Double, onChange: @escaping @Sendable (TrayText) -> Void) {
        self.interval = interval
        self.onChange = onChange
    }

    public func start() { queue.async { self.startTimer() } }

    public func stop() {
        queue.async {
            self.timer?.cancel()
            self.timer = nil
        }
    }

    public func setInterval(_ seconds: Double) {
        queue.async {
            self.interval = seconds
            if self.timer != nil { self.startTimer() }
        }
    }

    public func fetchDetails(_ completion: @escaping @Sendable (Details) -> Void) {
        queue.async {
            completion(Details(
                memoryUsedBytes: self.memory?.usedBytes,
                memoryTotalBytes: self.memory?.totalBytes,
                diskFreeBytes: self.disk?.freeBytes,
                hottestChipSensor: self.temperature?.hottest,
                batteryTemperature: readBatteryTemperature()
            ))
        }
    }

    private func startTimer() {
        timer?.cancel()
        lastTick = nil
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(100))
        timer.setEventHandler { [unowned self] in tick(at: monotonicSeconds()) }
        self.timer = timer
        timer.resume()
    }

    private func tick(at now: Double) {
        // After a pause, sleep or long stall the old baselines would average
        // over the gap, so start again from this moment.
        if isGap(since: lastTick, now: now, interval: interval) {
            cpuSampler.reset()
            networkSampler.reset()
        }
        lastTick = now

        cpu = cpuSampler.sample().replacing(cpu)
        memory = memorySampler.sample().replacing(memory)
        network = networkSampler.sample(at: now).replacing(network)

        // Half an interval of slack, so timer jitter can't delay these by a whole tick.
        if now + interval / 2 >= nextTemperature {
            nextTemperature = now + Self.temperatureInterval
            temperature = temperatureSampler.sample().replacing(temperature)
        }
        if now + interval / 2 >= nextDisk, !diskCheckRunning {
            nextDisk = now + Self.diskInterval
            checkDisk()
        }
        report()
    }

    /// Runs on its own queue so a slow or stuck disk check can't hold up the other readings.
    private func checkDisk() {
        diskCheckRunning = true
        diskQueue.async {
            let usage = readDiskUsage()
            self.queue.async {
                self.diskCheckRunning = false
                self.disk = usage
                self.report()
            }
        }
    }

    private func report() {
        var text = TrayText()
        text.upload = formatSpeed(network?.upload)
        text.download = formatSpeed(network?.download)
        text.cpu = formatPercent(cpu)
        text.memory = formatPercent(memory?.fraction)
        text.disk = formatPercent(disk?.usedFraction)
        text.temperature = formatTemperature(temperature?.average)
        guard text != lastReported else { return }
        lastReported = text
        onChange(text)
    }
}

/// Whether too long has passed since the last tick to trust a difference across it.
func isGap(since last: Double?, now: Double, interval: Double) -> Bool {
    guard let last else { return true }
    return now - last > interval * 3 + 1
}

/// Seconds on a clock that never goes backwards and keeps counting during sleep.
func monotonicSeconds() -> Double {
    Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1e9
}
