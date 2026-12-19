import CSystem

struct ByteCounters: Equatable {
    var received: UInt64
    var sent: UInt64
}

struct NetworkSpeed: Equatable, Sendable {
    /// Bytes per second.
    var download: Double
    var upload: Double
}

/// Bytes moved between two snapshots, tracked per interface.
///
/// An interface that is new, or whose counter went backwards because it was
/// reset, contributes nothing for that interval instead of a false spike.
func bytesMoved(from old: [String: ByteCounters], to new: [String: ByteCounters]) -> ByteCounters {
    var moved = ByteCounters(received: 0, sent: 0)
    for (name, now) in new {
        guard let before = old[name] else { continue }
        if now.received >= before.received { moved.received += now.received - before.received }
        if now.sent >= before.sent { moved.sent += now.sent - before.sent }
    }
    return moved
}

/// Physical interfaces only (Wi-Fi, Ethernet, tethering). VPN tunnels are left
/// out because their traffic also passes through a physical interface.
func isPhysicalInterface(_ name: String) -> Bool { name.hasPrefix("en") }

final class NetworkSampler {
    private var last: (counters: [String: ByteCounters], time: Double)?

    func reset() { last = nil }

    /// - Parameter time: monotonic time in seconds.
    func sample(at time: Double) -> Reading<NetworkSpeed> {
        guard let now = read() else { return .unavailable }
        defer { last = (now, time) }
        guard let last, time > last.time else { return .warmingUp }
        let moved = bytesMoved(from: last.counters, to: now)
        let seconds = time - last.time
        return .value(NetworkSpeed(download: Double(moved.received) / seconds, upload: Double(moved.sent) / seconds))
    }

    private func read() -> [String: ByteCounters]? {
        let count = cs_interface_count()
        guard count > 0 else { return nil }
        var result: [String: ByteCounters] = [:]
        withUnsafeTemporaryAllocation(of: CChar.self, capacity: 16) { name in
            var received: UInt64 = 0
            var sent: UInt64 = 0
            for index in 1...count where cs_interface_read(index, name.baseAddress, &received, &sent) {
                let interface = String(cString: name.baseAddress!)
                if isPhysicalInterface(interface) {
                    result[interface] = ByteCounters(received: received, sent: sent)
                }
            }
        }
        return result
    }
}
