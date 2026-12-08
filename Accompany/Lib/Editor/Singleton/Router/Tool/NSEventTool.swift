//
//  NSEventTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/7.
//

@MainActor
final class NSEventTool {
    private(set) var scrolling : CursorScrolling = CursorScrolling()
        
    func setScrolling (_ s : CursorScrolling) {
        scrolling = s
        
        // 手指拖曳(phase)、慣性(momentumPhase)、滑鼠滾輪(兩者皆空) 都放行；began/ended 多半 delta 為 0
        guard s.delta.raw != .zero else { return }
        Router.s.stateTree.run(.cursorScroll(s.delta, s.mod))
    }
}
