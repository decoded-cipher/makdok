/// The text shown in the tray. The tray redraws only when this changes.
public struct TrayText: Equatable, Sendable {
    public var upload = missing
    public var download = missing
    public var cpu = missing
    public var memory = missing
    public var disk = missing
    public var temperature = missing

    public init() {}

    static let missing = "--"
}

func formatPercent(_ fraction: Double?) -> String {
    guard let fraction, fraction.isFinite else { return TrayText.missing }
    return "\(Int((min(max(fraction, 0), 1) * 100).rounded()))%"
}

func formatTemperature(_ celsius: Double?) -> String {
    guard let celsius, celsius.isFinite else { return TrayText.missing }
    return "\(Int(celsius.rounded()))°C"
}

/// At most three digits and a unit, so the column never changes width.
func formatSpeed(_ bytesPerSecond: Double?) -> String {
    guard let bytesPerSecond, bytesPerSecond.isFinite, bytesPerSecond >= 0 else { return TrayText.missing }
    var value = min(bytesPerSecond / 1000, 999_000_000)
    var unit = "K"
    for larger in ["M", "G"] where value.rounded() >= 1000 {
        value /= 1000
        unit = larger
    }
    let needsDecimal = unit != "K" && (value * 10).rounded() < 100
    return "\(needsDecimal ? oneDecimal(value) : String(Int(value.rounded())))\(unit)/s"
}

private func oneDecimal(_ value: Double) -> String {
    let tenths = Int((value * 10).rounded())
    return "\(tenths / 10).\(tenths % 10)"
}
