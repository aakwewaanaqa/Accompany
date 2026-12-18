//
//  Router+AnchorDrag.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// g：在正對相機的平面上自由拖曳；再按 x / y / z 鎖軸，Shift+x / y / z 鎖平面。
    /// Return 確定；Esc（或 ⌘Z）取消：點回到拖曳前，直接回到選點模式（鎖軸中按也是整段取消）。
    /// 不包 Repo.s.mutate：handle 的 get/set 自己會碰 Repo，包了會撞 exclusivity
    func freeDrag() -> StateChain {
        repo.beginUndoGroup()   // 按 g 到放開：整段拖曳 = 一步 undo（回到選點／相機模式時結束）
        return StateChain { self.stateTag = "anchor.dragging" }
        .guarder { self.isDragging }
        .onKeyToPop(.return, eat: true)
        .onKeyToPop(.escape, eat: true, onPop: { self.cancelDrag() })
        .onKeyCall(self.screenNudge("o", [ 0, -1]))
        .onKeyCall(self.screenNudge("l", [ 0, +1]))
        .onKeyCall(self.screenNudge("k", [-1,  0]))
        .onKeyCall(self.screenNudge(";", [+1,  0]))
        .onCursorMove(self.constrainedMove(.free))
        .onCursorScroll { delta, mod in
            // 沿「相機 → anchor」視線推遠／拉近：畫面位置不變，只改深度。
            // 用倍率縮放距離：遠的推得快、近的推得慢，而且永遠不會穿過相機（距離恆 > 0）
            let camPos = self.canvasTool.camera.pos
            let scale  = pow(self.initArgs.scrollDepthRate, -delta.y)
            self.anchorTool.selectionSet.forEach { selected in
                guard let worldPos = selected.anchor.get()?.pos else { return }
                selected.setByWorldPos(camPos + (worldPos - camPos) * scale)
            }
        }
        .onKey("x") { self.axisDrag ("x", "x",  [1, 0, 0].cv3()) }
        .onKey("y") { self.axisDrag ("y", "y",  [0, 1, 0].cv3()) }
        .onKey("z") { self.axisDrag ("z", "z",  [0, 0, 1].cv3()) }
        .onKey("X") { self.planeDrag("X", "yz", [1, 0, 0].cv3()) }
        .onKey("Y") { self.planeDrag("Y", "xz", [0, 1, 0].cv3()) }
        .onKey("Z") { self.planeDrag("Z", "xy", [0, 0, 1].cv3()) }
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
        .guarder { self.isDragging }
        .onKeyToPop(.return, eat: false)
        .onKeyToPop(.escape, eat: true, onPop: { self.cancelDrag() })
        .onCursorMove(self.constrainedMove(.plane(normal: normal)))
        return switchDragMode(chain, except: key)
    }

    /// 拖曳中按 x / y / z：移動鎖在那條世界軸上。
    /// 把軸投影到螢幕，滑鼠位移沿著它換算成世界距離，所以 anchor 會剛好跟著游標走（跟縮放、視角無關）。
    func axisDrag(_ key: KeyEquivalent, _ name: String, _ axis: CVec3<Space.World>) -> StateChain {
        let chain = StateChain { self.stateTag = "anchor.dragging.\(name)" }
        .guarder { self.isDragging }
        .onKeyToPop(.return, eat: false)
        .onKeyToPop(.escape, eat: true, onPop: { self.cancelDrag() })
        .onKeyCall(OnKeyCallOp(key: "o") { self.nudge(axis, +self.initArgs.axisNudgeStep) })
        .onKeyCall(OnKeyCallOp(key: "l") { self.nudge(axis, -self.initArgs.axisNudgeStep) })
        .onCursorMove(self.constrainedMove(.slider(axis: axis)))
        return switchDragMode(chain, except: key)
    }

    /// 游標移動 delta → 整組選取照 kind 的約束「剛性平移」。
    /// 只用選取的中心點算一次 World 位移，再套到每個點：
    /// 透視下同樣 delta px，近的點走得少、遠的走得多；各算各的會讓點的相對位置跑掉（曲線變形）
    func constrainedMove(_ kind: HandleKind) -> (CVec2<Space.Canvas>) -> Void {
        { delta in
            let rc       = self.canvasTool.rc
            let selected = Array(self.anchorTool.selectionSet)
            let worlds   = selected.compactMap { $0.anchor.get()?.pos }
            guard !worlds.isEmpty else { return }

            // 從現在的世界座標重算畫面位置，不用上一幀的 selected.pos
            let center = worlds.reduce([0, 0, 0].cv3(), +) * (1 / Double(worlds.count))
            guard
                let canv  = rc.siseon(center).canv,
                let moved = kind.solve(center, canv + delta, rc)
            else { return }

            let offset = moved - center
            selected.forEach { s in
                guard let w = s.anchor.get()?.pos else { return }
                s.setByWorldPos(w + offset)
            }
        }
    }

    /// 鍵盤微調：所有選取的 anchor 沿 axis 走 step
    func nudge(_ axis: CVec3<Space.World>, _ step: Double) {
        anchorTool.selectionSet.forEach { selected in
            guard let worldPos = selected.anchor.get()?.pos else { return }
            selected.setByWorldPos(worldPos + axis * step)
        }
    }

    /// 鍵盤微調（自由拖曳）：所有選取的 anchor 在畫面上移 offset px
    func screenNudge(_ key: KeyEquivalent, _ offset: Vec2) -> OnKeyCallOp {
        OnKeyCallOp(key: key) {
            self.constrainedMove(.free)(offset.c2())   // 跟游標拖曳同一條路：整組剛性平移
        }
    }
}

extension Router {
    /// 拖曳模式成立的條件。取消時 undo 群組會關掉 → 各層拖曳模式（含鎖軸／鎖平面）一路彈回選點模式
    var isDragging : Bool {
        repo.isUndoGroupOpen && anchorTool.hasSelection && focusTool.focusing == "stage.detail.canvas"
    }

    /// Esc／⌘Z：取消這次拖曳，點回到拖曳前（不留 redo、不算一步 undo）
    func cancelDrag() { repo.cancelUndoGroup() }
}
