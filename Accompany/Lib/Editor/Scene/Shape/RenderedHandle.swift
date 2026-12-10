//
//  RenderedHandle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/10.
//


import SwiftUI
import simd

@MainActor
struct RenderedHandle : Identifiable, Hashable {
    nonisolated var id   : UUID { anchor.id }
    var anchor           : IdH<AnchorObject>
    var kind             : HandleKind = .free
    var pos              : CVec2<Space.Canvas>
    
    // 身分只看 anchor；pos 會隨相機變，不能進 hash
    nonisolated static func == (l: Self, r: Self) -> Bool { l.id == r.id }
    nonisolated func hash(into h: inout Hasher) { h.combine(id) }
        
    @discardableResult
    func setByWorldPos (_ newValue: CVec3<Space.World>) -> Bool {
        guard var copy = anchor.get() else { return false }
        copy.pos = newValue
        anchor.set(copy)
        return true
    }
}
