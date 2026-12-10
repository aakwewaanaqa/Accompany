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
        Repo.s.getStage().objects.compactMap({ $0 as? ShapeRenderable })
    }
    
    func renderShapes (_ rc: RenderContext) -> Void {
        let _ = shownShapes.compactMap({ s in
            s.renderShape(rc)
        }).flatMap({ $0 })
    }
}
