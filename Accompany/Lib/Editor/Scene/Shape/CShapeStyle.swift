//
//  CShapeStyle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

struct CShapeStyle : Hashable {
    var strokeColor : CColor = HueCrown.black
    var fillColor   : CColor = HueCrown.white
    var strokeWidth : Double = 1
    
    init(_ strokeColor: CColor = HueCrown.black, _ fillColor: CColor = HueCrown.white, _ strokeWidth: Double = 1) {
        self.strokeWidth = strokeWidth
        self.strokeColor = strokeColor
        self.fillColor = fillColor
    }
}

extension CShapeStyle {
    static func redLine (_ width: Double = 1) -> CShapeStyle {
        CShapeStyle(
            HueCrown.red,
            HueCrown.white,
            width
        )
    }
    static func greenLine (_ width: Double = 1) -> CShapeStyle {
        CShapeStyle(
            HueCrown.green,
            HueCrown.white,
            width
        )
    }
    static func blueLine (_ width: Double = 1) -> CShapeStyle {
        CShapeStyle(
            HueCrown.blue,
            HueCrown.white,
            width
        )
    }
}
