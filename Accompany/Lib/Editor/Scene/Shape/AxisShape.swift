//
//  AxisShape.swift
//  Accompany
//

import SwiftUI

/// 原點出發的 xyz 三軸：只存參數，每幀算出來（沒有 anchor，不能拖）
/// 三軸各一色，所以不掛 StyleOwner（StyleOwner 只有一份 style）
@MainActor
struct AxisShape     : StageObject, StageShape, ShapeRenderable {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "axis"
    var length       : Double = 100
    var strokeWidth  : Double = 1
    var xColor       : CColor = HueCrown.red
    var yColor       : CColor = HueCrown.green
    var zColor       : CColor = HueCrown.blue

    var axes : [(tip: CVec3<Space.World>, color: CColor)] {
        [
            (CVec3(raw: [length, 0, 0]), xColor),
            (CVec3(raw: [0, length, 0]), yColor),
            (CVec3(raw: [0, 0, length]), zColor),
        ]
    }

    func renderShape (_ rc: RenderContext) -> [Path] {
        guard
            let ctx   = rc.ctx,
            let canvO = rc.trySiseon(CVec3(raw: [0, 0, 0]))?.canv
        else { return [] }
        let stroke = StrokeStyle(lineWidth: strokeWidth, lineCap: .round, lineJoin: .round)

        return axes.compactMap { axis in
            guard let canvT = rc.trySiseon(axis.tip)?.canv else { return nil }
            let path = Path { p in
                p.move    (to: canvO.toCG())
                p.addLine (to: canvT.toCG())
            }
            ctx.stroke(path, with: .color(axis.color.color), style: stroke)
            return path
        }
    }
}
