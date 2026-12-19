import Foundation

struct DiskUsage: Equatable, Sendable {
    var freeBytes: Double
    var totalBytes: Double
    var usedFraction: Double { totalBytes > 0 ? min(max(1 - freeBytes / totalBytes, 0), 1) : 0 }
}

/// Startup disk usage, counting space macOS can clear on demand as free.
///
/// This call is slow (several milliseconds, and it writes about 285 system log
/// entries), so it must run rarely and off the main thread.
func readDiskUsage() -> DiskUsage? {
    var url = URL(fileURLWithPath: "/")
    url.removeAllCachedResourceValues()
    guard
        let values = try? url.resourceValues(forKeys: [
            .volumeTotalCapacityKey, .volumeAvailableCapacityKey, .volumeAvailableCapacityForImportantUsageKey,
        ]),
        let total = values.volumeTotalCapacity, total > 0
    else { return nil }
    // macOS reports 0 here when it cannot work out the clearable space.
    if let free = values.volumeAvailableCapacityForImportantUsage, free > 0 {
        return DiskUsage(freeBytes: Double(free), totalBytes: Double(total))
    }
    guard let free = values.volumeAvailableCapacity else { return nil }
    return DiskUsage(freeBytes: Double(free), totalBytes: Double(total))
}
