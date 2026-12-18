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

    var camTarget : CVec3<Space.World>? {
        if self.anchorTool.isSingleSelection {
            return self.anchorTool.selected?.anchor.get()?.pos
        }
        else if self.anchorTool.isMultiSelection {
            return self.anchorTool.selectionSet.compactMap { $0.anchor.get()?.pos }.center
        }
        
        // 沒選點：對準選取 shape 的所有把手中心；什麼都沒選就原點
        let handles = self.anchorTool.renderedHandle.compactMap { $0.anchor.get()?.pos }
        return handles.isEmpty ? [0, 0, 0].cv3() : handles.center
    }

    /// 相機平移的唯一入口。不 clamp：相機限制位置會在 orbit／dolly 時卡住。要在 drawCall 裡呼叫。
    func panCamera(_ v: CVec3<Space.World>) {
        canvasTool.camera.pos += v
    }

    /// scroll 控制相機：平移；Shift = 左右繞 target、上下拉近拉遠。多個狀態共用。
    func cameraScroll(_ delta: CVec2<Space.Canvas>, _ mod: EventModifiers) {
        // 相機不吃 trackpad 慣性：手指離開就停，不然會暈
        guard self.nsEventTool.scrolling.momentumPhase.isEmpty else { return }
        // Option：FPS 式原地轉頭。左右 = yaw、上下 = pitch
        guard !mod.contains(.option) else {
            let rate = self.initArgs.scrollLookDegPerPoint
            repo.drawCall {
                self.canvasTool.camera.look(yaw: Degree(degree: -delta.x * rate), pitch: Degree(degree: -delta.y * rate))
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
            self.panCamera(target + offset * (newDist / dist) - pos)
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
