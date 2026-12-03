//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

@MainActor
@Observable
final class Router {
    static let s   = Router()
    let layer3     = LayerTool()
    let anchorTool = AnchorTool()
    let shapeTool  = ShapeTool()
    let focusTool  = FocusTool()

    var stateTag  : String = ""
    var stateTree = StateTree()
    
    private init() {
        stateTree = StateTree {
            StateChain { self.stateTag = "cameraControlling" }
            .guarder { self.focusTool.focusing == "stage.detail.canvas" }
            .onPredict { self.anchorTool.hasSelection } next: {
                StateChain { self.stateTag = "anchorSelected" }
                .guarder { self.anchorTool.hasSelection && self.focusTool.focusing == "stage.detail.canvas" }
                .onKeyToPop(.escape, onPop: { self.anchorTool.clearSelection() })
                .onKey("g") {
                    StateChain { self.stateTag = "anchorDragging" }
                    .guarder { self.focusTool.focusing == "stage.detail.canvas" }
                    .onKeyToPop(.escape, onPop: { })
                }
            }
        }
    }
}
