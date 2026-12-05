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
        Repo.s.getStage().nodes.compactMap({ $0.shape?.get() as? ShapeRenderable })
    }
    
    func renderShapes (_ ctx: GraphicsContext) -> Void {
        let _ = shownShapes.compactMap({ s in
            s.renderShape(ctx)
        }).flatMap({ $0 })
    }
}
