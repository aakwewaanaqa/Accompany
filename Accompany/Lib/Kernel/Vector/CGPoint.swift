//
//  CGPoint.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/28.
//

import SwiftUI

extension CGPoint : @retroactive ExpressibleByArrayLiteral {
    public init(arrayLiteral elements: Double...) {
        precondition(elements.count >= 2)
        self.init()
        x = elements[0]
        y = elements[1]
    }
    
    public typealias ArrayLiteralElement = Double
}

extension CGPoint {
    var vec2 : Vec2 { Vec2(x: x, y: y) }
}
