//
//  Line.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

struct RenderParam {
    var style : CShapeStyle
    var ctx   : GraphicsContext
}

struct ShapeLine : StageNodeShape {
    var style : CShapeStyle = CShapeStyle()
    var a     : CVec3<Space.Model>
    var b     : CVec3<Space.Model>
    
    init(a: Vec3, b: Vec3, _ style: CShapeStyle = CShapeStyle()) {
        self.a = a.c3()
        self.b = b.c3()
        self.style = style
    }
    
    func render (_ mtcp: ModelToCanvasParam, _ rp: RenderParam) -> Bool {
        guard
            let a = a.toCanvas(mtcp),
            let b = b.toCanvas(mtcp)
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
    
    func getHandles (_ mtrx: CVec4x4<Space.Model, Space.World>) -> [Handle] {
        [
            Handle(pos: mtrx.transformPoint(a)),
            Handle(pos: mtrx.transformPoint(b))
        ]
    }
}
