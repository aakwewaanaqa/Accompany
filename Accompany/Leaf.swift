import SwiftUI

// 從 rb-art 的 RbArt::Leaf#to_svg 搬過來：一段莖接一片左右對稱的葉子。
// 之後要跟 Ruby 輸出的 SVG 做比對測試，所以計算順序刻意保持一致。
struct Leaf {
    var root = CGPoint(x: 0, y: 180)
    var direction = CGPoint(x: 0, y: -1)
    var stemLength: CGFloat = 40
    var stemWidth: CGFloat = 6
    var leafLength: CGFloat = 280
    var leafWidth: CGFloat = 150

    var toLeft: CGPoint { direction.rotated(.pi / 2) }
    var stemEnd: CGPoint { root + direction * stemLength }
    var tip: CGPoint { root + direction * (stemLength + leafLength) }

    // 葉子最寬那側的控制點（Ruby 裡的 leaf_l_p2），拖它就是改葉寬。
    var widthHandle: CGPoint { stemEnd + toLeft * ((stemWidth + leafWidth) / 2) }

    var path: Path {
        let stemLRoot = root + toLeft * (stemWidth / 2)
        let stemLEnd = stemLRoot + direction * stemLength
        let leafLP2 = stemLEnd + toLeft * (leafWidth / 2)
        let leafLP3 = (leafLP2 + tip) * 0.5

        let mirror = { (p: CGPoint) in p.reflected(across: root, tip) }
        let stemRRoot = mirror(stemLRoot)
        let stemREnd = mirror(stemLEnd)
        let leafRP2 = mirror(leafLP2)
        let leafRP3 = mirror(leafLP3)

        var path = Path()
        path.move(to: stemRRoot)
        path.addLine(to: stemLRoot)
        path.addLine(to: stemLEnd)
        path.addCurve(to: tip, control1: leafLP2, control2: leafLP3)
        path.addCurve(to: stemREnd, control1: leafRP3, control2: leafRP2)
        path.addLine(to: stemRRoot)
        path.closeSubpath()
        return path
    }

    // MARK: - 控制點

    enum Handle: CaseIterable {
        case root, tip, width
    }

    func position(of handle: Handle) -> CGPoint {
        switch handle {
        case .root: root
        case .tip: tip
        case .width: widthHandle
        }
    }

    // 把控制點拖到 point，反推回參數。
    mutating func move(_ handle: Handle, to point: CGPoint) {
        switch handle {
        case .root:
            // 拖根部 = 整片平移
            root = point
        case .tip:
            // 拖尖端 = 改方向和葉長，莖長不變
            let v = point - root
            guard v.length > 1 else { return }
            direction = v.normalized
            leafLength = max(1, v.length - stemLength)
        case .width:
            // 只取垂直於主軸的分量，沿主軸方向的移動忽略
            let side = abs((point - stemEnd).dot(toLeft))
            leafWidth = max(1, side * 2 - stemWidth)
        }
    }
}
