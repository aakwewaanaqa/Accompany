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
}
