//
//  CArtStyle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

struct CArtStyle : Hashable, Codable {
    var strokeColor : CColor = HueCrown.black
    var fillColor   : CColor? = nil            // nil = 不填色（跟透明色不同）
    var strokeWidth : Double = 1
    var curveSample : Int    = 50
    
    init(_ strokeColor: CColor = HueCrown.black, _ fillColor: CColor? = nil, _ strokeWidth: Double = 1) {
        self.strokeWidth = strokeWidth
        self.strokeColor = strokeColor
        self.fillColor = fillColor
    }
}

extension CArtStyle {
    static func redLine (_ width: Double = 1) -> CArtStyle {
        CArtStyle(
            HueCrown.red,
            nil,
            width
        )
    }
    static func greenLine (_ width: Double = 1) -> CArtStyle {
        CArtStyle(
            HueCrown.green,
            nil,
            width
        )
    }
    static func blueLine (_ width: Double = 1) -> CArtStyle {
        CArtStyle(
            HueCrown.blue,
            nil,
            width
        )
    }
}
