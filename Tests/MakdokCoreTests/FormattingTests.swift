import Darwin
import Testing
@testable import MakdokCore

@Suite struct FormattingTests {
    @Test(arguments: [
        (0, "0K/s"), (1_024, "1K/s"), (999_400, "999K/s"), (999_600, "1.0M/s"), (1_250_000, "1.3M/s"),
        (9_940_000, "9.9M/s"), (9_960_000, "10M/s"), (999_400_000, "999M/s"), (999_600_000, "1.0G/s"), (12_000_000_000, "12G/s"),
    ] as [(Double, String)])
    func speed(value: Double, expected: String) { #expect(formatSpeed(value) == expected) }

    @Test func speedStaysNarrow() {
        for exponent in stride(from: 0.0, to: 11.9, by: 0.01) {
            let text = formatSpeed(tenToThe(exponent))
            #expect(text.count <= 6, "\(text)")
        }
    }

    @Test func percent() {
        #expect(formatPercent(0.294) == "29%")
        #expect(formatPercent(0.867) == "87%")
        #expect(formatPercent(1.2) == "100%")
        #expect(formatPercent(-0.1) == "0%")
    }

    @Test func temperature() { #expect(formatTemperature(61.6) == "62°C") }

    @Test func missingAndBrokenValuesShowDashes() {
        #expect(formatSpeed(nil) == "--")
        #expect(formatSpeed(-1) == "--")
        #expect(formatPercent(.nan) == "--")
        #expect(formatTemperature(.infinity) == "--")
    }
}

private func tenToThe(_ exponent: Double) -> Double { pow(10, exponent) }
