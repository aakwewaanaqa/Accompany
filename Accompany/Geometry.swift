import CoreGraphics

// CGPoint 同時當作點和向量用，對應 rb-art 的 RbArt::Geometry::Point。
extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, k: CGFloat) -> CGPoint { CGPoint(x: a.x * k, y: a.y * k) }

    var length: CGFloat { (x * x + y * y).squareRoot() }
    var normalized: CGPoint { length == 0 ? .zero : self * (1 / length) }

    func dot(_ other: CGPoint) -> CGFloat { x * other.x + y * other.y }
    func distance(to other: CGPoint) -> CGFloat { (self - other).length }

    func rotated(_ theta: CGFloat) -> CGPoint {
        CGPoint(x: x * cos(theta) - y * sin(theta), y: x * sin(theta) + y * cos(theta))
    }

    // 以 a→b 這條直線為鏡面反射，對應 Segment#reflect。
    func reflected(across a: CGPoint, _ b: CGPoint) -> CGPoint {
        let axis = (b - a).normalized
        let v = self - a
        return a + axis * (2 * v.dot(axis)) - v
    }
}
