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
    static var s : Router   = Router()
    var initArgs : InitArgs = InitArgs()
    
    let nsEventTool  = NSEventTool()
    let nsTickerTool = NSTickerTool()
    
    let layerTool   = LayerTool()
    let anchorTool  = AnchorTool()
    let shapeTool   = ShapeTool()
    let focusTool   = FocusTool()
    let canvasTool  = CanvasTool()
    let transTool   = TransformTool()
        
    var stateTag  : String = ""
    var stateTree = StateTree()
        
    struct InitArgs {
        var worldBounds : CBounds<Space.World> = .hundred
    }
    
    init() {
        stateTree = StateTree {
            StateChain { self.stateTag = "camera.controlling" }
            .guarder { self.focusTool.focusing == "stage.detail.canvas" }
            .onKeyCall(Router.cameraFlyOps)
            .onCursorScroll({ delta, mod in
                Repo.s.drawCall {
                    let mtrx = self.canvasTool.camera.trans.toParentMtrx
                    // Shift：上下滑 = 前進後退（沿相機看的方向）；沒按：上下左右平移
                    let local : Vec3 = mod.contains(.shift)
                        ? [0, 0, -delta.y]
                        : [-delta.x, +delta.y, 0]
                    let dir = mtrx.transformDirection(local).c3(Space.World.self) * 0.1
                    self.panCamera(dir)
                }
            })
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
