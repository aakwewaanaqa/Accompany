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
struct ShapeLine : StageShape, StageObject {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var node         : RidH<StageNode>?
    var anchorA      : RidH<ShapeAnchor>
    var anchorB      : RidH<ShapeAnchor>
    var style        : CShapeStyle = CShapeStyle()
        
    func render (_ type: RenderType, _ ctx: GraphicsContext, _ canvasSize: CGSize) -> Bool {
        guard
            let node = node,
            let mtrx = node.get()?.toViewMtrx,
            let dataA = anchorA.get()?.pos,
            let dataB = anchorB.get()?.pos,
            case let cam = Repo.s.stage.renderingCamera,
            let a = dataA.toCanvas(mtrx, cam, canvasSize),
            let b = dataB.toCanvas(mtrx, cam, canvasSize)
        else { return false }
        
        switch type {
        case .Shape:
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
        case .Anchor:
            let aHandle     = Path { p in p.drawDiamond(a, [7, 7].toCVec2()) }
            let bHandle     = Path { p in p.drawDiamond(b, [7, 7].toCVec2()) }
            let strokeStyle = StrokeStyle(
                lineWidth: style.strokeWidth,
                lineCap: .round,
                lineJoin: .round)
            ctx.stroke(
                aHandle,
                with: .color(HandleRendering.handleStyle.strokeColor.color),
                style: strokeStyle)
            ctx.stroke(
                bHandle,
                with: .color(HandleRendering.handleStyle.strokeColor.color),
                style: strokeStyle)
        }
        
        return true
    }
}
