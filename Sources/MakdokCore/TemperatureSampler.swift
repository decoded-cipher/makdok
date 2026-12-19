import Foundation
import IOKit

struct ChipTemperature: Equatable, Sendable {
    /// Degrees Celsius.
    var average: Double
    var hottest: Double
}

/// Combines sensor values, ignoring the impossible ones some sensors return.
func chipTemperature(from values: [Double]) -> ChipTemperature? {
    let valid = values.filter { $0 > 0 && $0 < 130 }
    guard let hottest = valid.max() else { return nil }
    return ChipTemperature(average: valid.reduce(0, +) / Double(valid.count), hottest: hottest)
}

/// Reads the chip's die temperature sensors.
///
/// Apple has no public API for this. The functions are looked up at run time so
/// that a macOS update that removes them costs this one reading, not the app.
final class TemperatureSampler {
    private typealias CreateClient = @convention(c) (CFAllocator?) -> Unmanaged<AnyObject>?
    private typealias SetMatching = @convention(c) (AnyObject, CFDictionary) -> Int32
    private typealias CopyServices = @convention(c) (AnyObject) -> Unmanaged<CFArray>?
    private typealias CopyProperty = @convention(c) (AnyObject, CFString) -> Unmanaged<AnyObject>?
    private typealias CopyEvent = @convention(c) (AnyObject, Int64, Int32, Int64) -> Unmanaged<AnyObject>?
    private typealias GetFloatValue = @convention(c) (AnyObject, Int32) -> Double

    private struct Functions {
        var createClient: CreateClient
        var setMatching: SetMatching
        var copyServices: CopyServices
        var copyProperty: CopyProperty
        var copyEvent: CopyEvent
        var getFloatValue: GetFloatValue

        init?() {
            guard let library = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY) else { return nil }
            func find<T>(_ name: String, as type: T.Type) -> T? {
                dlsym(library, name).map { unsafeBitCast($0, to: type) }
            }
            guard
                let createClient = find("IOHIDEventSystemClientCreate", as: CreateClient.self),
                let setMatching = find("IOHIDEventSystemClientSetMatching", as: SetMatching.self),
                let copyServices = find("IOHIDEventSystemClientCopyServices", as: CopyServices.self),
                let copyProperty = find("IOHIDServiceClientCopyProperty", as: CopyProperty.self),
                let copyEvent = find("IOHIDServiceClientCopyEvent", as: CopyEvent.self),
                let getFloatValue = find("IOHIDEventGetFloatValue", as: GetFloatValue.self)
            else { return nil }
            self.createClient = createClient
            self.setMatching = setMatching
            self.copyServices = copyServices
            self.copyProperty = copyProperty
            self.copyEvent = copyEvent
            self.getFloatValue = getFloatValue
        }
    }

    private static let temperatureEvent: Int64 = 15
    private static let temperatureField: Int32 = 15 << 16

    private let functions = Functions()
    private var client: AnyObject?
    private var sensors: [AnyObject] = []

    func sample() -> Reading<ChipTemperature> {
        guard let functions else { return .unavailable }
        if sensors.isEmpty { findSensors(functions) }
        let values = sensors.compactMap { sensor -> Double? in
            guard let event = functions.copyEvent(sensor, Self.temperatureEvent, 0, 0)?.takeRetainedValue() else { return nil }
            return functions.getFloatValue(event, Self.temperatureField)
        }
        guard let temperature = chipTemperature(from: values) else {
            sensors = [] // Look them up again next time.
            return .unavailable
        }
        return .value(temperature)
    }

    private func findSensors(_ functions: Functions) {
        guard let client = functions.createClient(nil)?.takeRetainedValue() else { return }
        // Apple's vendor-defined usage page, temperature sensors.
        let matching = ["PrimaryUsagePage": 0xff00, "PrimaryUsage": 5] as CFDictionary
        _ = functions.setMatching(client, matching)
        let services = functions.copyServices(client)?.takeRetainedValue() as? [AnyObject] ?? []
        // Several sensors share each name and location. Reading one per name gives
        // the same average to within 0.1°C, and every read skipped saves a round
        // trip to another process.
        var names: Set<String> = []
        sensors = services.filter {
            guard let name = functions.copyProperty($0, "Product" as CFString)?.takeRetainedValue() as? String else { return false }
            return name.hasPrefix("PMU tdie") && names.insert(name).inserted
        }
        self.client = client
    }
}

/// Battery temperature in degrees Celsius, or nil on Macs without a battery.
func readBatteryTemperature() -> Double? {
    let battery = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
    guard battery != 0 else { return nil }
    defer { IOObjectRelease(battery) }
    let value = IORegistryEntryCreateCFProperty(battery, "Temperature" as CFString, nil, 0)?.takeRetainedValue()
    return (value as? Int).map { Double($0) / 100 }
}
