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
    
    /// hideHelpers：相機預覽時不畫 grid／axis（SVG 也不輸出它們）
    func renderShapes (_ rc: RenderContext, hideHelpers: Bool = false) -> Void {
        for s in shownShapes {
            if hideHelpers && (s is GridShape || s is AxisShape) { continue }
            _ = s.renderShape(rc)
        }
    }
}
