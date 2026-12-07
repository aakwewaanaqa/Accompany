//
//  Router 2.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/5.
//


import SwiftUI

@MainActor
@Observable
final class Router {
    static let s   = Router()
    let layerTool  = LayerTool()
    let anchorTool = AnchorTool()
    let shapeTool  = ShapeTool()
    let focusTool  = FocusTool()
    let canvasTool = CanvasTool()
    
    var stateTag  : String = ""
    var stateTree = StateTree()

    private init() {
        stateTree = StateTree {
            StateChain { self.stateTag = "camera.controlling" }
            .guarder { self.focusTool.focusing == "stage.detail.canvas" }
            .onKeyCall(Router.cameraFlyOps)
            .onPredict { self.anchorTool.hasSelection } next: {
                StateChain { self.stateTag = "anchor.selected" }
                .guarder { self.anchorTool.hasSelection && self.focusTool.focusing == "stage.detail.canvas" }
                .onKeyToPop(.escape, onPop: { self.anchorTool.clearSelection() })
                .onKeyCall(Router.cameraFlyOps)
                .onKey("g") { self.freeDrag() }
            }
        }
    }
}
