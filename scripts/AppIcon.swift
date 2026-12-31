import AppKit

/// Draws the app icon, the menu bar's keyboard on a dark tile, into an iconset folder. Run it with `make icon`.
@main
@MainActor
enum AppIcon {
    /// Apple's icon grid: a tile with a clear margin around it.
    private static let canvas: CGFloat = 1024
    private static let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    private static let corner: CGFloat = 186
    private static let keyboardScale: CGFloat = 26
    private static let top = CGColor(srgbRed: 0.33, green: 0.35, blue: 0.37, alpha: 1)
    private static let bottom = CGColor(srgbRed: 0.11, green: 0.12, blue: 0.14, alpha: 1)

    static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[1])
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // Nothing below 64 pixels: macOS puts a light frame around those. It scales this one down instead.
        try png(pixels: 64).write(to: folder.appending(path: "icon_32x32@2x.png"))
        for size in [128, 256, 512] {
            try png(pixels: size).write(to: folder.appending(path: "icon_\(size)x\(size).png"))
            try png(pixels: size * 2).write(to: folder.appending(path: "icon_\(size)x\(size)@2x.png"))
        }
    }

    private static func png(pixels: Int) -> Data {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // KeyboardIcon is drawn with y pointing down.
        let scale = CGFloat(pixels) / canvas
        context.translateBy(x: 0, y: CGFloat(pixels))
        context.scaleBy(x: scale, y: -scale)

        context.saveGState()
        context.addPath(CGPath(roundedRect: tile, cornerWidth: corner, cornerHeight: corner, transform: nil))
        context.clip()
        let gradient = CGGradient(colorsSpace: space, colors: [top, bottom] as CFArray, locations: nil)!
        context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: tile.minY), end: CGPoint(x: 0, y: tile.maxY),
                                   options: [])
        context.restoreGState()

        let keyboard = KeyboardIcon.path.boundingBoxOfPath
        context.translateBy(x: tile.midX, y: tile.midY)
        context.scaleBy(x: keyboardScale, y: keyboardScale)
        context.translateBy(x: -keyboard.midX, y: -keyboard.midY)
        context.addPath(KeyboardIcon.path)
        context.setFillColor(.white)
        context.fillPath()

        return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    }
}
