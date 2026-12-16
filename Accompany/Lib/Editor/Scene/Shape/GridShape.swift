//
//  GridShape.swift
//  Accompany
//

import SwiftUI

/// XZ 平面上的格線：只存參數，線每幀從參數算出來（沒有 anchor，不能拖）
@MainActor
struct GridShape     : StageObject, StageShape, ShapeRenderable {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "grid"
    var halfSize     : Double = 100      // 從原點往兩邊延伸多遠
    var spacing      : Double = 2        // 每條線的間距
    var majorEvery   : Int    = 5        // 每幾條畫一條粗（主）線
    var style        : CArtStyle = CArtStyle(CColor(raw: [0, 0, 0, 0.2]))   // 主線顏色；細線用一半 alpha

    /// 每條線的兩端（World），和它是不是主線
    var lines : [(a: CVec3<Space.World>, b: CVec3<Space.World>, major: Bool)] {
        let n = Int(halfSize / spacing)
        return (-n...n).flatMap { i -> [(a: CVec3<Space.World>, b: CVec3<Space.World>, major: Bool)] in
            let v     = Double(i) * spacing
            let major = i % majorEvery == 0
            return [
                (CVec3(raw: [v, 0, -halfSize]), CVec3(raw: [v, 0, halfSize]), major),
                (CVec3(raw: [-halfSize, 0, v]), CVec3(raw: [halfSize, 0, v]), major),
            ]
        }
    }

    func renderShape (_ rc: RenderContext) -> [Path] {
        guard let ctx = rc.ctx else { return [] }
        let stroke = StrokeStyle(lineWidth: style.strokeWidth, lineCap: .round, lineJoin: .round)
        let majorColor = style.strokeColor.color
        let minorColor = majorColor.opacity(0.5)

        return lines.compactMap { l in
            guard
                let canvA = rc.trySiseon(l.a)?.canv,
                let canvB = rc.trySiseon(l.b)?.canv
            else { return nil }
            let path = Path { p in
                p.move    (to: canvA.toCG())
                p.addLine (to: canvB.toCG())
            }
            ctx.stroke(path, with: .color(l.major ? majorColor : minorColor), style: stroke)
            return path
        }
    }
}

extension GridShape : StyleOwner {}
