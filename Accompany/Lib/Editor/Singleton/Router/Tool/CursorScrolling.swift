//
//  CursorScrollEtte.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/7.
//


import SwiftUI

extension NSEvent.ModifierFlags {
    /// AppKit 和 SwiftUI 的 modifier bit 排列不同，不能直接轉 rawValue，要逐個對應
    func toEventModifiers() -> EventModifiers {
        [
            (NSEvent.ModifierFlags.shift,    EventModifiers.shift),
            (.control,  .control),
            (.option,   .option),
            (.command,  .command),
            (.capsLock, .capsLock),
        ]
        .filter { self.contains($0.0) }
        .reduce(into: EventModifiers()) { $0.insert($1.1) }
    }
}

struct CursorScrolling {
    var delta   : CVec2<Space.Canvas> = CVec2.zero
    var precise : Bool                = false
    var phase   : NSEvent.Phase       = .ended
    var momentumPhase : NSEvent.Phase = []
    var mod     : EventModifiers      = EventModifiers()
}
