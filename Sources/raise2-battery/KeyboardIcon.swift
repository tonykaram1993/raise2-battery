import CoreGraphics

/// The two halves of a Raise 2, turned the way they sit on a desk. Drawn with y pointing down.
@MainActor
enum KeyboardIcon {
    static let size = CGSize(width: 27, height: 14)

    static let path: CGPath = {
        // The inner edges differ: the gap between the halves is a zigzag of even width.
        let left = half(edges: [10.6, 9.8, 10.6, 11.6])
        let right = half(edges: [11.9, 12.7, 11.9, 10.9])
        let turn = 9 * CGFloat.pi / 180
        let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 24, ty: 0)
        let whole = CGAffineTransform(a: 0.9, b: 0, c: 0, d: 0.9, tx: 1.2, ty: 1.4)

        let path = CGMutablePath()
        path.addPath(left, transform: rotation(turn, around: CGPoint(x: 6, y: 7)).concatenating(whole))
        path.addPath(right, transform: mirror
            .concatenating(rotation(-turn, around: CGPoint(x: 18, y: 7)))
            .concatenating(CGAffineTransform(translationX: 2.8, y: 0))
            .concatenating(whole))
        return path
    }()

    private static func rotation(_ angle: CGFloat, around center: CGPoint) -> CGAffineTransform {
        CGAffineTransform(translationX: -center.x, y: -center.y)
            .concatenating(CGAffineTransform(rotationAngle: angle))
            .concatenating(CGAffineTransform(translationX: center.x, y: center.y))
    }

    /// A left half: key rows with a stepped inner edge, then the thumb keys, then the palm rest.
    /// `edges` holds where each of the four steps ends, from top to bottom.
    private static func half(edges: [CGFloat]) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 2.2, y: 0.5))
        for (edge, (top, bottom)) in zip(edges, [(0.5, 2.6), (2.6, 4.5), (4.5, 6.2), (6.2, 8.9)]) {
            path.addLine(to: CGPoint(x: edge, y: top))
            path.addLine(to: CGPoint(x: edge, y: bottom))
        }
        path.addLine(to: CGPoint(x: 9.8, y: 8.9))
        path.addQuadCurve(to: CGPoint(x: 9, y: 9.5), control: CGPoint(x: 9.2, y: 8.9))
        path.addLine(to: CGPoint(x: 8.1, y: 12.9))
        path.addQuadCurve(to: CGPoint(x: 7.3, y: 13.5), control: CGPoint(x: 7.9, y: 13.5))
        path.addLine(to: CGPoint(x: 1.3, y: 13.5))
        path.addQuadCurve(to: CGPoint(x: 0.6, y: 12.8), control: CGPoint(x: 0.6, y: 13.5))
        path.addLine(to: CGPoint(x: 0.3, y: 6.8))
        path.addQuadCurve(to: CGPoint(x: 0.6, y: 5.7), control: CGPoint(x: 0.3, y: 6.2))
        path.addLine(to: CGPoint(x: 0.9, y: 5.1))
        path.addQuadCurve(to: CGPoint(x: 1, y: 4.4), control: CGPoint(x: 1, y: 4.8))
        path.addLine(to: CGPoint(x: 1, y: 1.7))
        path.addQuadCurve(to: CGPoint(x: 2.2, y: 0.5), control: CGPoint(x: 1, y: 0.5))
        path.closeSubpath()
        return path
    }
}
