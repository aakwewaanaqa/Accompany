//
//  Handle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

enum HandleRendering {
    static let handleStyle                  = CShapeStyle()
    static let selectedHandleColor : Color  = Color(nsColor: .controlAccentColor)
    static let diamondHandleSize   : Double = 15
}

extension Path {
    mutating func drawDiamondHandle(_ center: CVec2<Space.Canvas>) -> Void {
        let size  = HandleRendering.diamondHandleSize
        let top   = center - [0, (size / 2)].toCVec2()
        let bot   = center + [0, (size / 2)].toCVec2()
        let left  = center - [(size / 2), 0].toCVec2()
        let right = center + [(size / 2), 0].toCVec2()
        
        self.move(to: top.cg)
        self.addLine(to: right.cg)
        self.addLine(to: bot.cg)
        self.addLine(to: left.cg)
        self.closeSubpath()
    }
}
