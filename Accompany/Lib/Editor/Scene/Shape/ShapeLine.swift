//
//  Line.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

struct RenderParam {
    var style      : CShapeStyle
    var ctx        : GraphicsContext
}

@MainActor
struct ShapeLine : StageNodeShape, StageObject {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var node         : RidH<StageNode>?
    var anchorA      : RidH<ShapeAnchor>
    var anchorB      : RidH<ShapeAnchor>
    var style        : CShapeStyle = CShapeStyle()
        
    func render (_ ctx: GraphicsContext, _ canvasSize: CGSize) -> Bool {
        guard
            let node = node,
            let mtrx = node.get()?.toViewMtrx,
            let dataA = anchorA.get()?.pos,
            let dataB = anchorB.get()?.pos,
            case let cam = Repo.s.stage.renderingCamera,
            let a = dataA.toCanvas(mtrx, cam, canvasSize),
            let b = dataB.toCanvas(mtrx, cam, canvasSize)
        else { return false }
        
        let path = Path { p in
            p.move(to: a.toCG())
            p.addLine(to: b.toCG())
        }
        ctx.stroke(
            path,
            with: .color(style.strokeColor.color),
            style: StrokeStyle(
                lineWidth: style.strokeWidth,
                lineCap: .round,
                lineJoin: .round))
        return true
    }
}
