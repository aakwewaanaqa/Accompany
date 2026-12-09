//
//  CArtStyle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

struct CArtStyle : Hashable {
    var strokeColor : CColor = HueCrown.black
    var fillColor   : CColor = HueCrown.white
    var strokeWidth : Double = 1
    var curveSample : Int    = 50
    
    init(_ strokeColor: CColor = HueCrown.black, _ fillColor: CColor = HueCrown.white, _ strokeWidth: Double = 1) {
        self.strokeWidth = strokeWidth
        self.strokeColor = strokeColor
        self.fillColor = fillColor
    }
}

extension CArtStyle {
    static func redLine (_ width: Double = 1) -> CArtStyle {
        CArtStyle(
            HueCrown.red,
            HueCrown.white,
            width
        )
    }
    static func greenLine (_ width: Double = 1) -> CArtStyle {
        CArtStyle(
            HueCrown.green,
            HueCrown.white,
            width
        )
    }
    static func blueLine (_ width: Double = 1) -> CArtStyle {
        CArtStyle(
            HueCrown.blue,
            HueCrown.white,
            width
        )
    }
}
