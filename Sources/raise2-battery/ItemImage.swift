import AppKit

/// Draws the picture in the menu bar: the keyboard, and the two halves' percentages when both are known.
@MainActor
enum ItemImage {
    private static let height: CGFloat = 20
    private static let gap: CGFloat = 4
    private static let labelWidth: CGFloat = 8
    private static let labelGap: CGFloat = 3
    private static let font = NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .semibold)

    static func keyboard(isLow: Bool) -> NSImage {
        image(width: KeyboardIcon.size.width, isLow: isLow) { drawKeyboard(isLow: isLow) }
    }

    /// Left on top, right below. A bolt replaces the letter of a half that charges.
    static func halves(left: Half?, right: Half?) -> NSImage {
        let isLow = Reading.halves(left: left, right: right).isLow
        let rows = [("L", left), ("R", right)].map { (letter: $0, half: $1, text: percentage($1)) }
        let textWidth = rows.map { ceil($0.text.size(withAttributes: [.font: font]).width) }.max() ?? 0
        let textEnd = KeyboardIcon.size.width + gap + labelWidth + labelGap + textWidth

        return image(width: textEnd, isLow: isLow) {
            drawKeyboard(isLow: isLow)
            for (index, row) in rows.enumerated() {
                let color = color(isLow: row.half?.isLow ?? false)
                let middle = height * (CGFloat(index) + 0.5) / 2
                let label = CGPoint(x: KeyboardIcon.size.width + gap + labelWidth / 2, y: middle)
                if row.half?.state == .charging {
                    drawBolt(at: label, color: color)
                } else {
                    let size = row.letter.size(withAttributes: [.font: font])
                    draw(row.letter, x: label.x - size.width / 2, middle: middle, color: color.withAlphaComponent(0.6))
                }
                let size = row.text.size(withAttributes: [.font: font])
                draw(row.text, x: textEnd - size.width, middle: middle, color: color)
            }
        }
    }

    /// A template follows the menu bar's color. Red has to be drawn as it is.
    private static func image(width: CGFloat, isLow: Bool, draw: @escaping @MainActor () -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: width, height: height), flipped: true) { _ in
            MainActor.assumeIsolated(draw)
            return true
        }
        image.isTemplate = !isLow
        return image
    }

    private static func percentage(_ half: Half?) -> String { half.map { "\($0.percent)%" } ?? "–" }

    private static func color(isLow: Bool) -> NSColor { isLow ? .systemRed : .labelColor }

    private static func drawKeyboard(isLow: Bool) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.translateBy(x: 0, y: (height - KeyboardIcon.size.height) / 2)
        context.addPath(KeyboardIcon.path)
        context.setFillColor(color(isLow: isLow).cgColor)
        context.fillPath()
        context.restoreGState()
    }

    private static func drawBolt(at center: CGPoint, color: NSColor) {
        let configuration = NSImage.SymbolConfiguration(pointSize: 7, weight: .regular)
            .applying(.init(paletteColors: [color]))
        guard let bolt = NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration) else { return }
        let origin = CGPoint(x: center.x - bolt.size.width / 2, y: center.y - bolt.size.height / 2)
        bolt.draw(in: NSRect(origin: origin, size: bolt.size), from: .zero, operation: .sourceOver, fraction: 1,
                  respectFlipped: true, hints: nil)
    }

    /// Centers the digits, not the whole line, on `middle`.
    private static func draw(_ text: String, x: CGFloat, middle: CGFloat, color: NSColor) {
        let top = middle + font.capHeight / 2 - font.ascender
        text.draw(at: CGPoint(x: x, y: top), withAttributes: [.font: font, .foregroundColor: color])
    }
}
