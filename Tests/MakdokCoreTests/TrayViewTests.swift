import AppKit
import Testing
@testable import Makdok
@testable import MakdokCore

@MainActor @Suite struct TrayViewTests {
    private func render(_ text: TrayText, dark: Bool = true) throws -> NSBitmapImageRep {
        let view = TrayView(frame: NSRect(x: 0, y: 0, width: TrayView.width, height: 37))
        view.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        view.text = text
        let image = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(TrayView.width) * 2, pixelsHigh: 74, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        image.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: image)
        return image
    }

    private func sample(_ upload: String, _ cpu: String, _ memory: String, _ disk: String, _ temperature: String) -> TrayText {
        var text = TrayText()
        (text.upload, text.download, text.cpu, text.memory, text.disk, text.temperature) = (upload, upload, cpu, memory, disk, temperature)
        return text
    }

    /// Runs of pixel columns that hold text in the top row. Letters of one value are closer than 3 points.
    private func items(_ image: NSBitmapImageRep, from start: Int = 0) -> [ClosedRange<Int>] {
        let columns = (start..<image.pixelsWide).filter { x in
            (0..<37).contains { (image.colorAt(x: x, y: $0)?.alphaComponent ?? 0) > 0.3 }
        }
        return columns.reduce(into: []) { runs, x in
            if let last = runs.last, x - last.upperBound <= 6 {
                runs[runs.count - 1] = last.lowerBound...x
            } else {
                runs.append(x...x)
            }
        }
    }

    private func gaps(_ items: [ClosedRange<Int>]) -> [Int] {
        zip(items, items.dropFirst()).map { $1.lowerBound - $0.upperBound - 1 }
    }

    @Test func widestValuesFitWithoutTouching() throws {
        let speed = try items(render(sample("999M/s", "", "", "", "")))
        #expect(speed.count == 2 && speed[0].lowerBound >= 1)
        let afterSpeed = Int(TrayView.speedRight) * 2
        let columns = try [speed[1]] + [
            sample("", "100%", "", "", ""), sample("", "", "100%", "", ""),
            sample("", "", "", "100%", ""), sample("", "", "", "", "100°C"),
        ].map { try #require(items(render($0), from: afterSpeed).first) }
        #expect(gaps(columns).allSatisfy { $0 >= 3 })
        #expect(columns.last!.upperBound < Int(TrayView.width) * 2 - 1)
    }

    @Test func gapsBetweenItemsAreEven() throws {
        let gaps = try gaps(items(render(sample("1K/s", "29%", "80%", "87%", "31°C")))).dropFirst()
        #expect(gaps.count == 4)
        #expect(gaps.max()! - gaps.min()! <= 2)
    }

    @Test(arguments: ["1K/s", "47K/s", "999K/s", "1.1M/s", "88M/s", "999M/s", "9.9G/s"])
    func arrowsStayNextToTheSpeed(speed: String) throws {
        let gap = try #require(gaps(items(render(sample(speed, "29%", "80%", "87%", "31°C")))).first)
        // The widest is "1.1M/s": a 1 is narrower than the space kept for each digit.
        #expect((7...14).contains(gap))
    }

    @Test func arrowsDoNotMoveWhenOnlyTheDigitsChange() throws {
        func arrow(_ speed: String) throws -> ClosedRange<Int>? { try items(render(sample(speed, "", "", "", ""))).first }
        #expect(try arrow("1K/s") == arrow("8K/s"))
        #expect(try arrow("11K/s") == arrow("88K/s"))
        #expect(try arrow("1K/s") != arrow("111K/s"))
    }

    /// Set MAKDOK_SNAPSHOT to a folder to save pictures of the tray.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["MAKDOK_SNAPSHOT"] != nil))
    func savesSnapshots() throws {
        let folder = URL(fileURLWithPath: ProcessInfo.processInfo.environment["MAKDOK_SNAPSHOT"]!)
        let usual = sample("1K/s", "29%", "80%", "87%", "31°C")
        try render(usual).representation(using: .png, properties: [:])!.write(to: folder.appending(path: "dark.png"))
        try render(usual, dark: false).representation(using: .png, properties: [:])!.write(to: folder.appending(path: "light.png"))
        try render(sample("999M/s", "100%", "100%", "100%", "100°C")).representation(using: .png, properties: [:])!.write(to: folder.appending(path: "widest.png"))
        var mixed = sample("1.2M/s", "7%", "75%", "79%", "58°C")
        mixed.download = "47K/s"
        try render(mixed).representation(using: .png, properties: [:])!.write(to: folder.appending(path: "mixed.png"))
    }
}
