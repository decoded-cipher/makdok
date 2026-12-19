import Darwin

/// Processor time counters since boot, summed over all cores.
struct CPUTicks: Equatable {
    var user: UInt32
    var system: UInt32
    var idle: UInt32
    var nice: UInt32

    /// Share of time spent busy since `earlier`, from 0 to 1.
    ///
    /// The counters are 32-bit and wrap after a few weeks of uptime, so the
    /// differences use wrapping subtraction.
    func busyFraction(since earlier: CPUTicks) -> Double? {
        let busy = UInt64(user &- earlier.user) + UInt64(system &- earlier.system) + UInt64(nice &- earlier.nice)
        let total = busy + UInt64(idle &- earlier.idle)
        return total == 0 ? nil : Double(busy) / Double(total)
    }
}

final class CPUSampler {
    private var last: CPUTicks?
    private let host = mach_host_self()

    deinit { mach_port_deallocate(mach_task_self_, host) }

    func reset() { last = nil }

    func sample() -> Reading<Double> {
        guard let now = read() else { return .unavailable }
        defer { last = now }
        guard let last, let busy = now.busyFraction(since: last) else { return .warmingUp }
        return .value(busy)
    }

    private func read() -> CPUTicks? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let t = info.cpu_ticks // user, system, idle, nice
        return CPUTicks(user: t.0, system: t.1, idle: t.2, nice: t.3)
    }
}
