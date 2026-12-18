//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

extension Router {
    /// onKeyPress 只會放行這些鍵。ops 陣列裡的鍵自動加入；不在 ops 裡的（onKey / onKeyToPop）列在這裡。
    /// 走系統指令的鍵（commandKeys）不放行：它們從 onDeleteCommand 進來，兩條路都收會做兩次
    var listenedKeys : Set<KeyEquivalent> {
        Set(cameraFlyOps.map(\.key) + drawingOps.map(\.key)).union(Router.modeKeys).subtracting(Router.commandKeys)
    }

    /// orbit／拉近拉遠的目標點 = 選取的中心 + 平移累積的偏移。
    /// 偏移只在「選取跟累積時一樣」才算 → 重新選取就自動回到選取中心，不用在選取變化時清空
    var camTarget : CVec3<Space.World>? {
        selectionCenter + (panSelection == selectionKey ? panOffset : [0, 0, 0].cv3())
    }

    /// 選取的中心：選了點 → 點的中心；沒選點 → 選取 shape 的所有把手中心；什麼都沒選 → 原點
    var selectionCenter : CVec3<Space.World> {
        if self.anchorTool.isSingleSelection, let pos = self.anchorTool.selected?.anchor.get()?.pos {
            return pos
        }
        if self.anchorTool.isMultiSelection {
            let ps = self.anchorTool.selectionSet.compactMap { $0.anchor.get()?.pos }
            if !ps.isEmpty { return ps.center }
        }
        let handles = self.anchorTool.renderedHandle.compactMap { $0.anchor.get()?.pos }
        return handles.isEmpty ? [0, 0, 0].cv3() : handles.center
    }

    /// 目前選取的版本（點、shape 各一個計數）：選取改過就不同，取消再選回同一批也算不同
    private var selectionKey : [Int] {
        [anchorTool.selectionRevision, layerTool.selectionRevision]
    }

    /// 相機平移的唯一入口：相機和 orbit 目標一起移（Blender／Unity 式）。不 clamp：相機限制位置會在 orbit／dolly 時卡住。
    /// 要在 drawCall 裡呼叫。拉近拉遠不走這裡（目標不能跟著跑），直接改 camera.pos
    func panCamera(_ v: CVec3<Space.World>) {
        canvasTool.camera.pos += v
        shiftTarget(v)
    }

    /// 只移 orbit 目標（相機不動）。重新選取過 → 偏移先歸零再累積
    func shiftTarget(_ v: CVec3<Space.World>) {
        if panSelection != selectionKey { panSelection = selectionKey; panOffset = [0, 0, 0].cv3() }
        panOffset += v
    }

    /// 目標回到選取中心（丟掉平移累積的偏移）
    func resetTarget() {
        panSelection = selectionKey
        panOffset    = [0, 0, 0].cv3()
    }

    /// 原地轉頭（Unity Scene view 的飛行模式）：目標以相機為圓心跟著轉，留在畫面上同一個位置、距離不變。
    /// 要在 drawCall 裡呼叫；target 先在外面算好（camTarget 會讀 Repo）
    func lookCamera(yaw: Degree, pitch: Degree, target: CVec3<Space.World>) {
        let before = canvasTool.camera.rot
        canvasTool.camera.look(yaw: yaw, pitch: pitch)
        let rel    = target.raw - canvasTool.camera.pos.raw
        let turned = canvasTool.camera.rot <* (before.inverse <* rel)   // 目標在相機座標裡的位置不變
        shiftTarget((turned - rel).cv3())
    }

    /// scroll 控制相機：平移；Shift = 左右繞 target、上下拉近拉遠。多個狀態共用。
    func cameraScroll(_ delta: CVec2<Space.Canvas>, _ mod: EventModifiers) {
        // 相機不吃 trackpad 慣性：手指離開就停，不然會暈
        guard self.nsEventTool.scrolling.momentumPhase.isEmpty else { return }
        // Option：FPS 式原地轉頭。左右 = yaw、上下 = pitch
        guard !mod.contains(.option) else {
            let rate = self.initArgs.scrollLookDegPerPoint
            guard let target = self.camTarget else { return }   // camTarget 會讀 Repo，先在 drawCall 外算好
            repo.drawCall {
                self.lookCamera(yaw: Degree(degree: -delta.x * rate), pitch: Degree(degree: -delta.y * rate), target: target)
            }
            return
        }
        guard mod.contains(.shift) else {
            repo.drawCall {
                let mtrx = self.canvasTool.camera.trans.toParentMtrx
                let dir  = mtrx.transformDirection([-delta.x, +delta.y, 0]).cv3(Space.World.self) * self.initArgs.scrollPanRate
                self.panCamera(dir)
            }
            return
        }
        // Shift：左右 = 繞 target 轉、上下 = 朝 target 拉近拉遠。不鎖軸：斜滑兩邊一起動
        guard let target = self.camTarget else { return }   // camTarget 會讀 Repo，先在 drawCall 外算好
        let locked = delta   // 要鎖軸就換回 self.nsEventTool.lockedDelta
        repo.drawCall {
            // orbit 的 delta 是弧長：換成「每 point 轉幾度」× 水平半徑，轉速才不會隨距離變慢
            let cam    = self.canvasTool.camera.pos
            let radius = ([cam.x - target.x, 0, cam.z - target.z] as Vec3).length
            let arc    = -locked.x * self.initArgs.scrollOrbitDegPerPoint * .pi / 180 * radius
            self.canvasTool.camera.orbit(target: target, delta: arc)
            // 倍率縮放到 target 的距離（遠快近慢），但不能比 dollyMinDist 近：不然 target 會跑進近剪裁平面、整個消失
            let pos     = self.canvasTool.camera.pos
            let offset  = pos - target
            let dist    = offset.length
            let minDist = self.canvasTool.camera.near + self.initArgs.dollyMinDist
            let newDist = max(dist * pow(self.initArgs.scrollDepthRate, locked.y), minDist)
            guard dist > 0 else { return }
            self.canvasTool.camera.pos = target + offset * (newDist / dist)   // 拉近拉遠：目標不動，不走 panCamera
        }
    }

    /// 觸控板捏合：張開往前、捏合往後，只沿視線移動（數學在 Camera.dollied）。factor = 這一小段的倍率變化
    func cameraPinch(_ factor: Double) {
        guard let target = self.camTarget else { return }   // camTarget 會讀 Repo，先在 drawCall 外算好
        repo.drawCall {
            let cam = self.canvasTool.camera
            self.canvasTool.camera.pos = cam.dollied(factor: factor, target: target, minDist: cam.near + self.initArgs.dollyMinDist)
        }
    }

    func makeCameraFlyOps() -> [OnKeyCallOp] { [
        /// Camera pan
        OnKeyCallOp(key: "o", onTrigger: { self.repo.drawCall { 
            self.panCamera([ 0, +1, 0].cv3())
        }}),
        OnKeyCallOp(key: "l", onTrigger: { self.repo.drawCall { 
            self.panCamera([ 0, -1, 0].cv3())
        }}),
        OnKeyCallOp(key: "k", onTrigger: { self.repo.drawCall { 
            let v : CVec3<Space.World> = self.canvasTool.camera.rot.left.cv3().set(y: 0)
            self.panCamera(v)
        }}),
        OnKeyCallOp(key: ";", onTrigger: { self.repo.drawCall { 
            let v : CVec3<Space.World> = self.canvasTool.camera.rot.right.cv3().set(y: 0)
            self.panCamera(v)
        }}),
        OnKeyCallOp(key: "O", onTrigger: { self.repo.drawCall { 
            let v : CVec3<Space.World> = self.canvasTool.camera.rot.forward.cv3().set(y: 0)
            self.panCamera(v)
        }}),
        OnKeyCallOp(key: "L", onTrigger: { self.repo.drawCall { 
            let v : CVec3<Space.World> = self.canvasTool.camera.rot.back.cv3().set(y: 0)
            self.panCamera(v)
        }}),
        /// Camera pan
        
        /// Camera orbit
        // camTarget 會讀 Repo，要在 drawCall 外先算好
        OnKeyCallOp(key: "K", onTrigger: {
            guard let target = self.camTarget else { return }
            self.repo.drawCall {  self.canvasTool.camera.orbit(target: target, delta: -1) }
        }),
        OnKeyCallOp(key: ":", onTrigger: {
            guard let target = self.camTarget else { return }
            self.repo.drawCall {  self.canvasTool.camera.orbit(target: target, delta: +1) }
        }),
        /// Camera orbit
    ] }
}

extension StateChain {
    /// 相機的所有輸入（按鍵 + scroll）一次掛上。要讓某個狀態能動相機，掛這一行就好。
    @MainActor func addRouterCamControls(_ r: Router) -> StateChain {
        self
        .onKeyCall(r.cameraFlyOps)
        .onCursorScroll { r.cameraScroll($0, $1) }
    }
}
