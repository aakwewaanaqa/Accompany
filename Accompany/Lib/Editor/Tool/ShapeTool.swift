//
//  ShapeTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/30.
//

import SwiftUI

@MainActor
final class ShapeTool : Tool {
    var shownShapes : [ShapeRenderable] {
        Repo.s.stage.nodes.compactMap({ $0.shape?.get() as? ShapeRenderable })
    }
    
    func renderShapes (_ ctx: GraphicsContext, _ size: CGSize) -> Void {
        let _ = shownShapes.compactMap({ s in
            s.renderShape(ctx, size)
        }).flatMap({ $0 })
    }
}
