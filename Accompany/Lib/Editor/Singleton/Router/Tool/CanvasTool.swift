//
//  CanvasTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/5.
//

@MainActor
final class CanvasTool {
    var camera : Camera        = Camera()         // 跨幀狀態：只在這裡改
    var rc     : RenderContext = RenderContext()  // 每幀快照：Canvas 繪製時從 camera 抄一份

    var size : CVec2<Space.Canvas> { rc.size }
    
    private(set) var cursor         : CVec2<Space.Canvas> = CVec2.zero
    private(set) var cursorDelta    : CVec2<Space.Canvas> = CVec2.zero
    private(set) var lastHoverEnded : Bool = true
    
    func setCursor (_ v : CVec2<Space.Canvas>?) {
        guard let v else {
            cursorDelta = CVec2.zero
            lastHoverEnded = true
            return
        }
        
        guard !lastHoverEnded else {     // 剛進來：只記位置，不算 delta
            cursor = v
            lastHoverEnded = false
            return
        }
        
        let newCursor  = v
        cursorDelta    = newCursor - cursor
        cursor         = newCursor
        lastHoverEnded = false
        Router.s.stateTree.run(.cursorMove(cursorDelta))
    }
}
