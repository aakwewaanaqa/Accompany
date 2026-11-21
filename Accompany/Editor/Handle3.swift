//
//  Handle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import SwiftUI

protocol Handle3 {
    associatedtype Value                  // PointHandle 是位置，旋轉 handle 是 Quat

    func draw    (_ ctx   : GraphicsContext, _ camera : Camera , _ value : Value, selected: Bool     ) -> Void
    func distance(_ mouse : CGPoint        , _ camera : Camera , _ value : Value                    ) -> Double
    func drag    (_ start : Value          , from     : CGPoint, to      : CGPoint, _ camera: Camera) -> Value
}
