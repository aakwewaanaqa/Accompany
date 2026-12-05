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
            StateChain { self.stateTag = "cameraControlling" }
            .guarder { self.focusTool.focusing == "stage.detail.canvas" }
            .onKeyCall(Router.cameraFlyOps)
            .onPredict { self.anchorTool.hasSelection } next: {
                StateChain { self.stateTag = "anchorSelected" }
                .guarder { self.anchorTool.hasSelection && self.focusTool.focusing == "stage.detail.canvas" }
                .onKeyToPop(.escape, onPop: { self.anchorTool.clearSelection() })
                .onKeyCall(Router.cameraFlyOps)
                .onKey("g") {
                    // 不包 Repo.s.mutate：handle 的 get/set 自己會碰 Repo，包了會撞 exclusivity
                    let moveUp = OnKeyCallOp(key: "o", onTrigger: {
                        Router.s.anchorTool.selectionSet.forEach { selected in
                            let pos = selected.pos
                            selected.setByCanvasPos(pos + [0, 1].toCVec2())
                        }
                    })
                    
                    StateChain { self.stateTag = "anchorDragging" }
                    .guarder { self.focusTool.focusing == "stage.detail.canvas" }
                    .onKeyToPop(.escape, onPop: { })
                    .onKeyCall(moveUp)
                }
            }
        }
    }
}
