//
//  Line.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

struct RenderParam {
    var style : CShapeStyle
    var ctx   : GraphicsContext
}

@MainActor
struct ShapeLine     : StageShape, StageObject, ShapeRenderable, AnchorRenderable {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var node         : IdH<StageNode>?
    var anchorA      : IdH<ShapeAnchor>
    var anchorB      : IdH<ShapeAnchor>
    var style        : CShapeStyle = CShapeStyle()
        
    func renderShape (_ ctx: GraphicsContext, _ canvasSize: CGSize) -> [Path] {
        guard
            let node     = node,
            let mtrx     = node.get()?.toViewMtrx,
            let dataA    = anchorA.get()?.pos,
            let dataB    = anchorB.get()?.pos,
            case let cam = Repo.s.stage.renderingCamera,
            let a        = dataA.toCanvas(mtrx, cam, canvasSize),
            let b        = dataB.toCanvas(mtrx, cam, canvasSize)
        else { return [] }

        let path = Path { p in
            p.move    (to : a.toCG())
            p.addLine (to : b.toCG())
        }
        ctx.stroke(
            path,
            with  : .color (style.strokeColor.color),
            style : StrokeStyle (
                lineWidth : style.strokeWidth,
                lineCap   : .round,
                lineJoin  : .round))
        
        return [path]
    }
    
    func renderAnchors (_ ctx: GraphicsContext, _ canvasSize: CGSize) -> [RenderedAnchor] {
        guard
            let node     = node,
            let mtrx     = node.get()?.toViewMtrx,
            let dataA    = anchorA.get()?.pos,
            let dataB    = anchorB.get()?.pos,
            case let cam = Repo.s.stage.renderingCamera,
            let a        = dataA.toCanvas (mtrx, cam, canvasSize),
            let b        = dataB.toCanvas (mtrx, cam, canvasSize)
        else { return [] }
        
        let aHandle     = Path { p in p.drawDiamondHandle(a) }
        let bHandle     = Path { p in p.drawDiamondHandle(b) }
        let strokeStyle = StrokeStyle(
            lineWidth : style.strokeWidth,
            lineCap   : .round,
            lineJoin  : .round)
        
        if Router.s.anchorTool.hasSelected (anchorA.id) {
            ctx.fill (aHandle, with : .color(HandleRendering.selectedHandleColor))
        }
        if Router.s.anchorTool.hasSelected (anchorB.id) {
            ctx.fill (bHandle, with : .color(HandleRendering.selectedHandleColor))
        }
        
        ctx.stroke (
            aHandle,
            with  : .color (HandleRendering.handleStyle.strokeColor.color),
            style : strokeStyle)
        ctx.stroke (
            bHandle,
            with  : .color (HandleRendering.handleStyle.strokeColor.color),
            style : strokeStyle)
        
        return [
            RenderedAnchor (
                anchor : anchorB,
                pos : b,
                worldPosProvider: node.readonly
            ),
            
            RenderedAnchor (
                anchor : anchorA,
                pos : a,
                worldPosProvider: node.readonly
            ),
        ]
    }
}
