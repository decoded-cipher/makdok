import Darwin

/// Page counts that go into the MEM reading.
struct MemoryPages: Equatable {
    var active: UInt64
    var inactive: UInt64
    var speculative: UInt64
    var wired: UInt64
    var compressed: UInt64
    var purgeable: UInt64
    var fileBacked: UInt64

    /// Pages in use that cannot simply be dropped. Same formula as DockX.
    var used: UInt64 {
        let held = active + inactive + speculative + wired + compressed
        let droppable = purgeable + fileBacked
        return held > droppable ? held - droppable : 0
    }
}

struct MemoryUsage: Equatable, Sendable {
    var usedBytes: Double
    var totalBytes: Double
    var fraction: Double { totalBytes > 0 ? usedBytes / totalBytes : 0 }
}

final class MemorySampler {
    private let host = mach_host_self()
    private let pageSize = Double(getpagesize())
    private let totalBytes: Double = {
        var bytes: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        return sysctlbyname("hw.memsize", &bytes, &size, nil, 0) == 0 ? Double(bytes) : 0
    }()

    deinit { mach_port_deallocate(mach_task_self_, host) }

    func sample() -> Reading<MemoryUsage> {
        guard totalBytes > 0, let pages = read() else { return .unavailable }
        return .value(MemoryUsage(usedBytes: Double(pages.used) * pageSize, totalBytes: totalBytes))
    }

    private func read() -> MemoryPages? {
        var info = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(host, HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return MemoryPages(
            active: UInt64(info.active_count),
            inactive: UInt64(info.inactive_count),
            speculative: UInt64(info.speculative_count),
            wired: UInt64(info.wire_count),
            compressed: UInt64(info.compressor_page_count),
            purgeable: UInt64(info.purgeable_count),
            fileBacked: UInt64(info.external_page_count)
        )
    }
}
