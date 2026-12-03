//
//  SceneShape.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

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
    
    func setByCanvasPos (_ newValue: CVec2<Space.Canvas>, _ size: CGSize) {
        guard let worldPos    = getWorldPos() else { return }
        let cam               = Repo.s.stage.renderingCamera
        let normal            = (cam.pos - worldPos).normalize
        let plane             = Plane(origin: worldPos.raw, normal: normal.raw)
        let ray               = cam.ray(newValue.cg.toProjection(size))
        guard let newWorldPos = ray.intersect(plane) else { return }
        self.setByWorldPos(newWorldPos.c3())
    }
}
