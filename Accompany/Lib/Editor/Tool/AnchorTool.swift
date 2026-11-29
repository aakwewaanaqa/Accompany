//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    var selectionSet     : Set<IdH<ShapeAnchor>> = []
    var selected         : IdH<ShapeAnchor>? { selectionSet.first }
    var isMultiSelection : Bool { selectionSet.count > 1 }
    
    struct Overlay : View {
        var layerTool : LayerTool  { Router.s.layer3     }
        var tool      : AnchorTool { Router.s.anchorTool }
        var isShapeSelected : Bool { layerTool.selected?.get()?.shape != nil }
        
        var body : some View {
            Canvas { ctx, size in
                
            }
        }
    }
}
