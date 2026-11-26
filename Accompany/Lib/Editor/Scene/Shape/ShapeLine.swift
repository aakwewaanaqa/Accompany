//
//  Line.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

struct RenderParam {
    var style : ShapeStyle
    var ctx   : GraphicsContext
}

struct ShapeLine : StageNodeShape {
    var style  : ShapeStyle = ShapeStyle()
    var aPoint : CVec3<Space.Model>
    var bPoint : CVec3<Space.Model>
    
    func render (_ mtcp: ModelToCanvasParam, _ rp: RenderParam) -> Bool {
        guard
            let a = aPoint.toCanvas(mtcp),
            let b = bPoint.toCanvas(mtcp)
        else { return false }
        
        let path = Path { p in
            p.move(to: a.toCG())
            p.addLine(to: b.toCG())
        }
        rp.ctx.stroke(
            path,
            with: .color(rp.style.strokeColor.color),
            style: StrokeStyle(
                lineWidth: rp.style.strokeWidth,
                lineCap: .round,
                lineJoin: .round))
        return true
    }
}
