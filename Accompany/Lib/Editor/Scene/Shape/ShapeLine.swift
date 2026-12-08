//
//  Line.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

@MainActor
struct ShapeLine     : StageShape, StageObject, ShapeRenderable, AnchorRenderable {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var node         : IdH<StageNode>?
    var anchorA      : IdH<ShapeAnchor>
    var anchorB      : IdH<ShapeAnchor>
    var style        : CArtStyle = CArtStyle()
        
    func renderShape (_ rc: RenderContext) -> [Path] {
        guard
            let node     = node,
            let mtrx     = node.get()?.toWorldMtrx,
            let modelA   = anchorA.get()?.pos,
            let modelB   = anchorB.get()?.pos
        else { return [] }
        
        let worldA  = mtrx.transformPoint(modelA)
        let worldB  = mtrx.transformPoint(modelB)
        let siseonA = rc.siseon(worldA)
        let siseonB = rc.siseon(worldB)
        
        guard
            let canvA = siseonA.canv,
            let canvB = siseonB.canv,
            let ctx   = rc.ctx
        else { return [] }

        let path = Path { p in
            p.move    (to : canvA.toCG())
            p.addLine (to : canvB.toCG())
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
    
    func renderAnchors (_ rc: RenderContext) -> [RenderedAnchor] {
        guard
            let node         = node,
            let mtrx         = node.get()?.toWorldMtrx,
            let modelA       = anchorA.get()?.pos,
            let modelB       = anchorB.get()?.pos,
            case let worldA  = mtrx.transformPoint(modelA),
            case let worldB  = mtrx.transformPoint(modelB),
            case let siseonA = Router.s.canvasTool.rc.siseon(worldA),
            case let siseonB = Router.s.canvasTool.rc.siseon(worldB),
            let canvA = siseonA.canv,
            let canvB = siseonB.canv,
            let ctx   = rc.ctx
        else { return [] }
        
        let aHandle     = Path { p in p.drawDiamondHandle(canvA) }
        let bHandle     = Path { p in p.drawDiamondHandle(canvB) }
        let handle      = Router.s.canvasTool.rc.style(HandleRendering.handleStyle)
        let selected    = Router.s.canvasTool.rc.style(HandleRendering.selectedHandleStyle)
        let fadeA       = Router.s.canvasTool.rc.fade(siseonA)
        let fadeB       = Router.s.canvasTool.rc.fade(siseonB)
        let strokeStyle = StrokeStyle(
            lineWidth : style.strokeWidth,
            lineCap   : .round,
            lineJoin  : .round)
        
        let rc          = Router.s.canvasTool.rc
        ctx.drawDropLine(siseonA, rc, handle.strokeColor.color)
        ctx.drawDropLine(siseonB, rc, handle.strokeColor.color)

        if Router.s.anchorTool.hasSelected (anchorA.id) {
            ctx.fill (aHandle, with : .color(selected.fillColor.color.opacity(fadeA)))
        }
        if Router.s.anchorTool.hasSelected (anchorB.id) {
            ctx.fill (bHandle, with : .color(selected.fillColor.color.opacity(fadeB)))
        }
        
        ctx.stroke (
            aHandle,
            with  : .color (handle.strokeColor.color.opacity(fadeA)),
            style : strokeStyle)
        ctx.stroke (
            bHandle,
            with  : .color (handle.strokeColor.color.opacity(fadeB)),
            style : strokeStyle)
        
        return [
            RenderedAnchor (
                anchor : anchorB,
                pos : canvB,
                worldPosProvider: node.readonly
            ),
            
            RenderedAnchor (
                anchor : anchorA,
                pos : canvA,
                worldPosProvider: node.readonly
            ),
        ]
    }
}
