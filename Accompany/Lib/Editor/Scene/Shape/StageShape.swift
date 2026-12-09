//
//  SceneShape.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI
import simd

@MainActor
protocol StageShape : StageObject {
    
}

@MainActor
struct RenderedHandle : Identifiable, Hashable {
    nonisolated var id   : UUID { anchor.id }
    var anchor           : IdH<AnchorObject>
    var kind             : HandleKind = .free
    var pos              : CVec2<Space.Canvas>
    var worldPosProvider : RidH<StageNode>

    // 身分只看 anchor；pos 會隨相機變，不能進 hash
    nonisolated static func == (l: Self, r: Self) -> Bool { l.id == r.id }
    nonisolated func hash(into h: inout Hasher) { h.combine(id) }
    
    func getWorldPos () -> CVec3<Space.World>? {
        guard
            let mtrx = worldPosProvider.get()?.toWorldMtrx,
            let pos  = anchor.get()?.pos
        else { return nil }
        return mtrx.transformPoint(pos)
    }
    
    @discardableResult
    func setByWorldPos (_ newValue: CVec3<Space.World>) -> Bool {
        guard
            let mtrx     = worldPosProvider.get()?.toWorldMtrx.inverse,
            var copy     = anchor.get()
        else { return false }
        
        copy.pos = mtrx.transformPoint(newValue)
        anchor.set(copy)
        return true
    }
    
    /// 把畫面上的點打回 3D。
    /// normal = nil → 照 kind 的約束（.free = 正對相機的平面）；給了 → 鎖在那個平面上（Shift+軸）
    func setByCanvasPos (_ newValue: CVec2<Space.Canvas>, as override: HandleKind? = nil) {
        let rc = Router.s.canvasTool.rc
        guard
            let origin = getWorldPos(),
            let newWorldPos = (override ?? kind).solve(origin, newValue, rc)
        else { return }
        self.setByWorldPos(newWorldPos)
    }
}
