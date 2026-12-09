//
//  NSEventTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/7.
//

@MainActor
final class NSEventTool {
    private(set) var scrolling : CursorScrolling = CursorScrolling()
    /// 這次手勢鎖定的主軸：0 = 左右、1 = 上下。手指放上去（began）時重設，第一個非零 delta 決定。
    private(set) var lockedAxis : Int? = nil

    /// 只留主軸的 delta；給「左右、上下做不同事」的操作用，避免斜滑時兩邊一起動
    var lockedDelta : CVec2<Space.Canvas> {
        let d    = scrolling.delta.raw
        let axis = lockedAxis ?? (abs(d.x) >= abs(d.y) ? 0 : 1)   // 滑鼠滾輪沒有手勢：每個 event 自己判斷
        return CVec2(raw: axis == 0 ? [d.x, 0] : [0, d.y])
    }

    func setScrolling (_ s : CursorScrolling) {
        scrolling = s
        if s.phase.contains(.began) { lockedAxis = nil }
        if lockedAxis == nil && s.delta.raw != .zero && !s.phase.isEmpty {
            lockedAxis = abs(s.delta.x) >= abs(s.delta.y) ? 0 : 1
        }
        
        // 手指拖曳(phase)、慣性(momentumPhase)、滑鼠滾輪(兩者皆空) 都放行；began/ended 多半 delta 為 0
        guard s.delta.raw != .zero else { return }
        Router.s.stateTree.run(.cursorScroll(s.delta, s.mod))
    }
}
