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
    
    private var camTarget : CVec3<Space.World>? {
        guard let targetNode = Router.s.layer3.selected?.get()
        else { return [0, 0, 0].toCVec3() }
        return targetNode.worldPos
    }
    
    private init() {
        stateTree = StateTree {
            StateChain { self.stateTag = "cameraControlling" }
            .guarder { self.focusTool.focusing == "stage.detail.canvas" }
            .onKeyCall("o") { Repo.s.mutate() { f in f.renderingCamera.pos += [ 0, +1, 0].toCVec3() }  }
            .onKeyCall("l") { Repo.s.mutate() { f in f.renderingCamera.pos += [ 0, -1, 0].toCVec3() }  }
            .onKeyCall("k") { Repo.s.mutate() { f in f.renderingCamera.pos += f.renderingCamera.rot.left.c3() }  }
            .onKeyCall(";") { Repo.s.mutate() { f in f.renderingCamera.pos += f.renderingCamera.rot.right.c3() }  }
            .onKeyCall("K") { Repo.s.mutate() { f in
                guard let target = self.camTarget else { return }
                f.renderingCamera.orbit(target: target, delta: -1)
            }}
            .onKeyCall(":") { Repo.s.mutate() { f in
                guard let target = self.camTarget else { return }
                f.renderingCamera.orbit(target: target, delta: +1)
            }}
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
