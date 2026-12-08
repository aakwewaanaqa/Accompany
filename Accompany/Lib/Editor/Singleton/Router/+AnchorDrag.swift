//
//  Router+AnchorDrag.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// g：在正對相機的平面上自由拖曳；再按 x / y / z 鎖軸，Shift+x / y / z 鎖平面。
    /// 不包 Repo.s.mutate：handle 的 get/set 自己會碰 Repo，包了會撞 exclusivity
    func freeDrag() -> StateChain {
        StateChain { self.stateTag = "anchor.dragging" }
        .guarder { self.anchorTool.hasSelection && self.focusTool.focusing == "stage.detail.canvas" }
        .onKeyToPop(.return, eat: true)
        .onKeyToPop(.escape, eat: true)
        .onKeyCall(self.screenNudge("o", [ 0, -1]))
        .onKeyCall(self.screenNudge("l", [ 0, +1]))
        .onKeyCall(self.screenNudge("k", [-1,  0]))
        .onKeyCall(self.screenNudge(";", [+1,  0]))
        .onCursorMove { delta in
            self.anchorTool.selectionSet.forEach { selected in
                selected.setByCanvasPos(selected.pos + delta)
            }
        }
        .onCursorScroll { delta, mod in
            // 沿「相機 → anchor」視線推遠／拉近：畫面位置不變，只改深度。
            // 用倍率縮放距離：遠的推得快、近的推得慢，而且永遠不會穿過相機（距離恆 > 0）
            let camPos = self.canvasTool.camera.pos
            let scale  = pow(Router.scrollDepthRate, -delta.y)
            self.anchorTool.selectionSet.forEach { selected in
                guard let worldPos = selected.getWorldPos() else { return }
                selected.setByWorldPos(camPos + (worldPos - camPos) * scale)
            }
        }
        .onKey("x") { self.axisDrag ("x", "x",  [1, 0, 0].toCVec3()) }
        .onKey("y") { self.axisDrag ("y", "y",  [0, 1, 0].toCVec3()) }
        .onKey("z") { self.axisDrag ("z", "z",  [0, 0, 1].toCVec3()) }
        .onKey("X") { self.planeDrag("X", "yz", [1, 0, 0].toCVec3()) }
        .onKey("Y") { self.planeDrag("Y", "xz", [0, 1, 0].toCVec3()) }
        .onKey("Z") { self.planeDrag("Z", "xy", [0, 0, 1].toCVec3()) }
    }

    static let dragModeKeys : [KeyEquivalent] = ["x", "y", "z", "X", "Y", "Z"]

    /// 鎖軸／鎖平面狀態裡按「別的」模式鍵：pop 但不吃掉，
    /// 鍵會回到 freeDrag，由它推進新的模式 → x 拖完直接 Shift+X 接著拖。
    /// 自己的鍵不處理：進來時那一下 pulse 就是自己的鍵，處理了會一進來就 pop。
    func switchDragMode(_ chain: StateChain, except own: KeyEquivalent) -> StateChain {
        Router.dragModeKeys
            .filter { $0 != own }
            .reduce(chain) { c, key in c.onKeyToPop(key, eat: false) }
    }

    /// 拖曳中按 Shift+x / y / z：鎖在垂直那條軸的平面上（Shift+Z = xy 平面）。
    func planeDrag(_ key: KeyEquivalent, _ name: String, _ normal: CVec3<Space.World>) -> StateChain {
        let chain = StateChain { self.stateTag = "anchor.dragging.\(name)" }
        .guarder { self.anchorTool.hasSelection && self.focusTool.focusing == "stage.detail.canvas" }
        .onKeyToPop(.return, eat: false)
        .onKeyToPop(.escape, eat: true)
        .onCursorMove { delta in
            let rc = self.canvasTool.rc
            self.anchorTool.selectionSet.forEach { selected in
                // 從現在的世界座標重算畫面位置，不用上一幀的 selected.pos
                guard let worldPos = selected.getWorldPos(),
                      let canv     = rc.siseon(worldPos).canv
                else { return }
                selected.setByCanvasPos(canv + delta, normal: normal)
            }
        }
        return switchDragMode(chain, except: key)
    }

    /// 拖曳中按 x / y / z：移動鎖在那條世界軸上。
    /// 把軸投影到螢幕，滑鼠位移沿著它換算成世界距離，所以 anchor 會剛好跟著游標走（跟縮放、視角無關）。
    func axisDrag(_ key: KeyEquivalent, _ name: String, _ axis: CVec3<Space.World>) -> StateChain {
        let chain = StateChain { self.stateTag = "anchor.dragging.\(name)" }
        .guarder { self.anchorTool.hasSelection && self.focusTool.focusing == "stage.detail.canvas" }
        .onKeyToPop(.return, eat: false)
        .onKeyToPop(.escape, eat: true)
        .onKeyCall(OnKeyCallOp(key: "o") { self.nudge(axis, +Router.axisNudgeStep) })
        .onKeyCall(OnKeyCallOp(key: "l") { self.nudge(axis, -Router.axisNudgeStep) })
        .onCursorMove { delta in
            let rc = self.canvasTool.rc
            self.anchorTool.selectionSet.forEach { selected in
                guard let worldPos = selected.getWorldPos(),
                      let s0       = rc.siseon(worldPos).canv,
                      let s1       = rc.siseon(worldPos + axis).canv
                else { return }
                let dir   = (s1 - s0).raw                 // 軸在螢幕上的方向，長度 = 1 單位幾 px
                let len2  = dir.dot(dir)
                guard len2 > 1e-6 else { return }         // 軸正對相機：螢幕上看不出方向，不動
                let t     = delta.raw.dot(dir) / len2
                selected.setByWorldPos(worldPos + axis * t)
            }
        }
        return switchDragMode(chain, except: key)
    }

    static let scrollDepthRate : Double = 1.01   // scroll 每 1 point，距離乘幾倍；反了就改成 1/1.01
    static let axisNudgeStep : Double = 1  // o / l 每按一下沿軸走幾個世界單位

    /// 鍵盤微調：所有選取的 anchor 沿 axis 走 step
    func nudge(_ axis: CVec3<Space.World>, _ step: Double) {
        anchorTool.selectionSet.forEach { selected in
            guard let worldPos = selected.getWorldPos() else { return }
            selected.setByWorldPos(worldPos + axis * step)
        }
    }

    /// 鍵盤微調（自由拖曳）：所有選取的 anchor 在畫面上移 offset px
    func screenNudge(_ key: KeyEquivalent, _ offset: Vec2) -> OnKeyCallOp {
        OnKeyCallOp(key: key) {
            self.anchorTool.selectionSet.forEach { selected in
                selected.setByCanvasPos(selected.pos + offset.c2())
            }
        }
    }
}
