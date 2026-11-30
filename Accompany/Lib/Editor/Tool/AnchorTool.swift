//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    var layerSelectedShapes : [Rendering] {
        Router.s.layer3.selectionSet.compactMap({
            $0.get()?.shape?.get() as? Rendering
        })
    }
    
    var selectionSet     : Set<IdH<ShapeAnchor>> = []
    var selected         : IdH<ShapeAnchor>? { selectionSet.first }
    var isMultiSelection : Bool { selectionSet.count > 1 }
    
    func renderAnchors (_ ctx: GraphicsContext, _ size: CGSize) -> Int {
        layerSelectedShapes.compactMap({
            $0.render(RenderType.Anchor, ctx, size)
        }).count(where: { $0 })
    }
}
