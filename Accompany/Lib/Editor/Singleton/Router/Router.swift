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
    /// 過渡用：目前這份文件的 Router（見 Workspace.current）
    static var s : Router { Workspace.current.router }
    /// 自己這份文件的 Repo：Router 裡的操作一律用它（不走 Repo.s），從哪裡被呼叫都不會改錯文件
    let repo : Repo
    var initArgs : InitArgs = InitArgs()
    
    let nsEventTool  = NSEventTool()
    let nsTickerTool = NSTickerTool()
    
    let layerTool   = LayerTool()
    let anchorTool  = AnchorTool()
    let shapeTool   = ShapeTool()
    let focusTool   = FocusTool()
    let canvasTool  = CanvasTool()
    let transTool   = TransformTool()
    let styleTool   = StyleTool()
        
    /// lazy：第一次用才建一次，之後重用；@ObservationIgnored 是因為 @Observable 不支援 lazy
    @ObservationIgnored lazy var cameraFlyOps : [OnKeyCallOp] = makeCameraFlyOps()
    @ObservationIgnored lazy var drawingOps   : [OnKeyCallOp] = makeDrawingOps()

    /// 平移帶著走的 orbit 目標偏移（見 camTarget）。panSelection = 累積偏移時的選取版本；重新選取過，偏移就不算了
    var panOffset    : CVec3<Space.World> = [0, 0, 0].cv3()
    var panSelection : [Int] = [0, 0]

    var stateTag  : String = ""
    var stateTree = StateTree()
        
    /// 編輯器手感（跟場景無關）。場景自己的設定放 Stage.prefs。
    struct InitArgs {
        var scrollPanRate          : Double = 0.1    // scroll 平移：每 1 point 走幾個世界單位
        var scrollOrbitDegPerPoint : Double = 0.5    // Shift+scroll 左右：每 1 point 轉幾度
        var scrollLookDegPerPoint  : Double = 0.2    // Option+scroll：原地轉頭，每 1 point 轉幾度
        var dollyMinDist           : Double = 5      // Shift+scroll 拉近：離 target 至少保持近剪裁平面 + 這麼遠
        var scrollDepthRate        : Double = 1.01   // scroll 推深度：每 1 point 距離乘幾倍；反了就改成 1/1.01
        var axisNudgeStep          : Double = 1      // 鎖軸時 o / l 每按一下沿軸走幾個世界單位
        var selectSensitivity      : Double = 30     // 點選 anchor 的判定半徑（px）
    }
    
    /// 單獨建一個（測試用）→ 給一份新的 Repo
    init(repo: Repo = Repo()) {
        self.repo = repo
        stateTree = StateTree {
            StateChain { self.stateTag = "camera.controlling"; self.repo.endUndoGroup() }
            .guarder { self.focusTool.isCanvas }
            .addRouterCamControls(self)
            .onKeyCall(self.drawingOps)
            .onKey("v") { self.cameraPreview() }
            .onPredict { self.anchorTool.hasSelection } next: {
                StateChain { self.stateTag = "anchor.selected"; self.repo.endUndoGroup() }
                .guarder { self.anchorTool.hasSelection && self.focusTool.isCanvas }
                .onKeyToPop(.escape, onPop: { self.anchorTool.clearSelection() })
                .addRouterCamControls(self)
                .onKeyCall(self.drawingOps)       // a：焦點 = 選取的點 → 新點跟它同深度
                .onKey("v") { self.cameraPreview() }
                .onKey("g") { self.freeDrag() }
            }
            StateChain { self.stateTag = "style.fill" }
            .guarder { self.focusTool.focusing == StyleWell.fillFocus }
            .onKeyCall("/")     { self.styleTool.edit { $0.fillColor = nil } }
            .onKeyCall(.return) { self.styleTool.openPanel(.fill) }
            StateChain { self.stateTag = "style.stroke" }
            .guarder { self.focusTool.focusing == StyleWell.strokeFocus }
            .onKeyCall(.upArrow)   { self.styleTool.nudgeWidth(+1) }
            .onKeyCall(.downArrow) { self.styleTool.nudgeWidth(-1) }
            .onKeyCall(.return)    { self.styleTool.openPanel(.stroke) }
        }
    }

    /// Style 圈圈要聽的鍵
    var styleKeys : Set<KeyEquivalent> { ["/", .return, .upArrow, .downArrow] }

    /// View 收到鍵 → 丟進 StateTree。canvas 和 Style 圈圈共用
    func forwardKey(_ press: KeyPress) -> KeyPress.Result {
        // shift / capsLock 已經反映在字元上（k→K、;→:），再比 modifier 會配不到
        stateTree.run(.inputKey(press.key, press.modifiers.subtracting([.shift, .capsLock])))
        return .handled
    }
}
