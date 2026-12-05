//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

extension Router {
    private var camTarget : CVec3<Space.World>? {
        guard let targetNode = Router.s.layerTool.selected?.get()
        else { return [0, 0, 0].toCVec3() }
        return targetNode.worldPos
    }

    static let cameraFlyOps : [OnKeyCallOp] = [
        /// Camera pan
        OnKeyCallOp(key: "o", onTrigger: { Repo.s.mutate { f in
            f.renderingCamera.pos += [ 0, +1, 0].toCVec3()
        }}),
        OnKeyCallOp(key: "l", onTrigger: { Repo.s.mutate { f in
            f.renderingCamera.pos += [ 0, -1, 0].toCVec3()
        }}),
        OnKeyCallOp(key: "k", onTrigger: { Repo.s.mutate { f in
            f.renderingCamera.pos += f.renderingCamera.rot.left.c3()
        }}),
        OnKeyCallOp(key: ";", onTrigger: { Repo.s.mutate { f in
            f.renderingCamera.pos += f.renderingCamera.rot.right.c3()
        }}),
        /// Camera pan
        
        /// Camera orbit
        // camTarget 會讀 Repo，要在 mutate 外先算好
        OnKeyCallOp(key: "K", onTrigger: {
            guard let target = Router.s.camTarget else { return }
            Repo.s.mutate { f in f.renderingCamera.orbit(target: target, delta: -1) }
        }),
        OnKeyCallOp(key: ":", onTrigger: {
            guard let target = Router.s.camTarget else { return }
            Repo.s.mutate { f in f.renderingCamera.orbit(target: target, delta: +1) }
        }),
        /// Camera orbit
    ]
}
