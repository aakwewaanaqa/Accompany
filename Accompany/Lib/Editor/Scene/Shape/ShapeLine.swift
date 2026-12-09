//
//  Line.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

@MainActor
struct ShapeLine     : StageObject, StageShape, ShapeRenderable, AnchorRenderable {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var node         : IdH<StageNode>?
    var anchorA      : IdH<AnchorObject>
    var anchorB      : IdH<AnchorObject>
    var style        : CArtStyle = CArtStyle()
        
    func renderShape (_ rc: RenderContext) -> [Path] {
        guard
            let node  = node?.get(),
            let canvA = node.siseon(anchorA, rc)?.canv,
            let canvB = node.siseon(anchorB, rc)?.canv,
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
    
    func renderAnchors (_ rc: RenderContext) -> [RenderedHandle] {
        guard
            let node         = node,
            let nodeObj      = node.get(),
            let siseonA      = nodeObj.siseon(anchorA, rc),
            let siseonB      = nodeObj.siseon(anchorB, rc),
            let canvA = siseonA.canv,
            let canvB = siseonB.canv,
            let ctx   = rc.ctx
        else { return [] }
        
        let aHandle     = Path { p in p.drawDiamondHandle(canvA) }
        let bHandle     = Path { p in p.drawDiamondHandle(canvB) }
        let handle      = rc.style(HandleRendering.handleStyle)
        let selected    = rc.style(HandleRendering.selectedHandleStyle)
        let fadeA       = rc.fade(siseonA)
        let fadeB       = rc.fade(siseonB)
        let strokeStyle = StrokeStyle(
            lineWidth : style.strokeWidth,
            lineCap   : .round,
            lineJoin  : .round)
        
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
            RenderedHandle (
                anchor : anchorB,
                pos : canvB,
                worldPosProvider: node.readonly
            ),
            
            RenderedHandle (
                anchor : anchorA,
                pos : canvA,
                worldPosProvider: node.readonly
            ),
        ]
    }
}
