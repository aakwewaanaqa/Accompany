//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

extension Router {
    /// onKeyPress 只會放行這些鍵。ops 陣列裡的鍵自動加入；不在 ops 裡的（onKey / onKeyToPop）列在這裡。
    static let listenedKeys : Set<KeyEquivalent> =
    Set(cameraFlyOps.map(\.key)).union(["g", .escape, .return, "x", "y", "z", "X", "Y", "Z"])

    private var camTarget : CVec3<Space.World>? {
        guard let targetNode = self.layerTool.selected?.get()
        else { return [0, 0, 0].toCVec3() }
        return targetNode.worldPos
    }

    /// 相機平移的唯一入口：一律 clamp 在 worldBounds 內。要在 drawCall 裡呼叫。
    func panCamera(_ v: CVec3<Space.World>) {
        canvasTool.camera.pos = initArgs.worldBounds.clamp(canvasTool.camera.pos + v)
    }

    static let cameraFlyOps : [OnKeyCallOp] = [
        /// Camera pan
        OnKeyCallOp(key: "o", onTrigger: { Repo.s.drawCall { 
            Router.s.panCamera([ 0, +1, 0].toCVec3())
        }}),
        OnKeyCallOp(key: "l", onTrigger: { Repo.s.drawCall { 
            Router.s.panCamera([ 0, -1, 0].toCVec3())
        }}),
        OnKeyCallOp(key: "k", onTrigger: { Repo.s.drawCall { 
            let v : CVec3<Space.World> = Router.s.canvasTool.camera.rot.left.c3().set(y: 0)
            Router.s.panCamera(v)
        }}),
        OnKeyCallOp(key: ";", onTrigger: { Repo.s.drawCall { 
            let v : CVec3<Space.World> = Router.s.canvasTool.camera.rot.right.c3().set(y: 0)
            Router.s.panCamera(v)
        }}),
        OnKeyCallOp(key: "O", onTrigger: { Repo.s.drawCall { 
            let v : CVec3<Space.World> = Router.s.canvasTool.camera.rot.forward.c3().set(y: 0)
            Router.s.panCamera(v)
        }}),
        OnKeyCallOp(key: "L", onTrigger: { Repo.s.drawCall { 
            let v : CVec3<Space.World> = Router.s.canvasTool.camera.rot.back.c3().set(y: 0)
            Router.s.panCamera(v)
        }}),
        /// Camera pan
        
        /// Camera orbit
        // camTarget 會讀 Repo，要在 drawCall 外先算好
        OnKeyCallOp(key: "K", onTrigger: {
            guard let target = Router.s.camTarget else { return }
            Repo.s.drawCall {  Router.s.canvasTool.camera.orbit(target: target, delta: -1) }
        }),
        OnKeyCallOp(key: ":", onTrigger: {
            guard let target = Router.s.camTarget else { return }
            Repo.s.drawCall {  Router.s.canvasTool.camera.orbit(target: target, delta: +1) }
        }),
        /// Camera orbit
    ]
}
