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
        guard let targetNode = Router.s.layerTool.selected?.get()
        else { return [0, 0, 0].toCVec3() }
        return targetNode.worldPos
    }

    static let cameraFlyOps : [OnKeyCallOp] = [
        /// Camera pan
        OnKeyCallOp(key: "o", onTrigger: { Repo.s.mutate { f in
            f.editorCamera.pos += [ 0, +1, 0].toCVec3()
        }}),
        OnKeyCallOp(key: "l", onTrigger: { Repo.s.mutate { f in
            f.editorCamera.pos += [ 0, -1, 0].toCVec3()
        }}),
        OnKeyCallOp(key: "k", onTrigger: { Repo.s.mutate { f in
            let v : CVec3<Space.World> = f.editorCamera.rot.left.c3().set(y: 0)
            f.editorCamera.pos += v
        }}),
        OnKeyCallOp(key: ";", onTrigger: { Repo.s.mutate { f in
            let v : CVec3<Space.World> = f.editorCamera.rot.right.c3().set(y: 0)
            f.editorCamera.pos += v
        }}),
        OnKeyCallOp(key: "O", onTrigger: { Repo.s.mutate { f in
            let v : CVec3<Space.World> = f.editorCamera.rot.forward.c3().set(y: 0)
            f.editorCamera.pos += v
        }}),
        OnKeyCallOp(key: "L", onTrigger: { Repo.s.mutate { f in
            let v : CVec3<Space.World> = f.editorCamera.rot.back.c3().set(y: 0)
            f.editorCamera.pos += v
        }}),
        /// Camera pan
        
        /// Camera orbit
        // camTarget 會讀 Repo，要在 mutate 外先算好
        OnKeyCallOp(key: "K", onTrigger: {
            guard let target = Router.s.camTarget else { return }
            Repo.s.mutate { f in f.editorCamera.orbit(target: target, delta: -1) }
        }),
        OnKeyCallOp(key: ":", onTrigger: {
            guard let target = Router.s.camTarget else { return }
            Repo.s.mutate { f in f.editorCamera.orbit(target: target, delta: +1) }
        }),
        /// Camera orbit
    ]
}
