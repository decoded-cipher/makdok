import AppKit
import MakdokCore

/// Two rows of text: values above labels.
///
/// The font and order match the DockX tray this app replaces. Columns are fixed and
/// evenly spaced, so the readings never shift as numbers change. Only the arrows move,
/// to stay next to the speeds.
final class TrayView: NSView {
    static let width: CGFloat = 161

    private static let font = NSFont.systemFont(ofSize: 9, weight: .semibold)
    private static let rowDistance: CGFloat = 11

    private static let arrowGap: CGFloat = 3
    static let speedRight: CGFloat = 45.5
    private static let cpuCenter: CGFloat = 63
    private static let memoryCenter: CGFloat = 91
    private static let diskCenter: CGFloat = 118.5
    private static let temperatureCenter: CGFloat = 146.5

    private enum Anchor { case center, right }

    var text = TrayText() {
        didSet { if text != oldValue { needsDisplay = true } }
    }

    private var lines: [String: (text: CTLine, width: CGFloat)] = [:]

    // The text can stay the same while the menu bar switches between light and dark.
    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }

    // Let clicks through to the status bar button, which opens the menu.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.labelColor.setFill()
        let arrowRight = Self.speedRight - max(steadyWidth(text.upload), steadyWidth(text.download)) - Self.arrowGap
        draw("↑", at: arrowRight, .right, row: 0)
        draw("↓", at: arrowRight, .right, row: 1)
        draw(text.upload, at: Self.speedRight, .right, row: 0)
        draw(text.download, at: Self.speedRight, .right, row: 1)
        draw(text.cpu, at: Self.cpuCenter, .center, row: 0)
        draw("CPU", at: Self.cpuCenter, .center, row: 1)
        draw(text.memory, at: Self.memoryCenter, .center, row: 0)
        draw("MEM", at: Self.memoryCenter, .center, row: 1)
        draw(text.disk, at: Self.diskCenter, .center, row: 0)
        draw("SSD", at: Self.diskCenter, .center, row: 1)
        draw(text.temperature, at: Self.temperatureCenter, .center, row: 0)
        draw("TEM", at: Self.temperatureCenter, .center, row: 1)
    }

    private func draw(_ string: String, at x: CGFloat, _ anchor: Anchor, row: CGFloat) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        let line = line(for: string)
        let left = anchor == .center ? x - line.width / 2 : x - line.width
        // Centre the capital letters of the two rows around the middle of the menu bar.
        let baseline = bounds.midY + Self.rowDistance / 2 - Self.font.capHeight / 2 - row * Self.rowDistance
        context.textPosition = CGPoint(x: left, y: baseline)
        CTLineDraw(line.text, context)
    }

    /// The width with every digit at its widest, so the arrows move only when the number
    /// of digits or the unit changes, not on every new value.
    private func steadyWidth(_ speed: String) -> CGFloat {
        line(for: String(speed.map { $0.isNumber ? "0" : $0 })).width
    }

    /// Laying out text is the costly part of drawing, and the same few strings keep coming back.
    private func line(for string: String) -> (text: CTLine, width: CGFloat) {
        if let cached = lines[string] { return cached }
        if lines.count >= 400 { lines.removeAll(keepingCapacity: true) }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: Self.font,
            // Take the colour from the context, so cached lines work in light and dark mode.
            NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
        ]
        let text = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
        let line = (text: text, width: CGFloat(CTLineGetTypographicBounds(text, nil, nil, nil)))
        lines[string] = line
        return line
    }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .staticText }
    override func accessibilityValue() -> Any? {
        "Upload \(text.upload), download \(text.download), CPU \(text.cpu), memory \(text.memory), "
            + "disk \(text.disk), chip temperature \(text.temperature)"
    }
}
