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
struct RenderedAnchor : Identifiable, Hashable {
    nonisolated var id   : UUID { anchor.id }
    var anchor           : IdH<ShapeAnchor>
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
    
    /// 把畫面上的點打回 3D：穿過 anchor 的平面跟視線求交。
    /// normal = nil → 正對相機的平面（自由拖曳）；給了 → 鎖在那個平面上（Shift+軸）
    func setByCanvasPos (_ newValue: CVec2<Space.Canvas>, normal: CVec3<Space.World>? = nil) {
        guard let worldPos    = getWorldPos() else { return }
        let cam               = Repo.s.getStage().editorCamera
        let n                 = normal ?? (cam.pos - worldPos).normalize
        let plane             = Plane(origin: worldPos.raw, normal: n.raw)
        let ray               = cam.ray(newValue.cg.toProjection())
        // 平面快要側對相機時，交點會飛到很遠，乾脆不動
        guard abs(simd_normalize(ray.direction).dot(simd_normalize(n.raw))) > 0.05 else { return }
        guard let newWorldPos = ray.intersect(plane) else { return }
        self.setByWorldPos(newWorldPos.c3())
    }
}
