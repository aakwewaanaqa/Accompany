//
//  Handle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import SwiftUI

protocol Handle3 {
    associatedtype Value                  // PointHandle 是位置，旋轉 handle 是 Quat

    // facing：World 方向，handle 自己決定怎麼表現（PointHandle 畫成指向那裡的三角形）。
    // size：Canvas 的大小，投影完換成 Canvas 座標才畫得對。
    func draw    (_ ctx   : GraphicsContext        , _ camera : Camera, _ size : CGSize, _ value : Value,
                  selected: Bool, facing: Vec3?) -> Void
    func distance(_ mouse : CVec2<Space.Projection>, _ camera : Camera, _ value : Value) -> Double
    // 滑鼠從 from 移到 to，start 會變成什麼。按住拖是 .free，G 再加上鎖軸；算不出來（軸正對相機）就 nil。
    func drag    (_ start : Value, from: CVec2<Space.Projection>, to: CVec2<Space.Projection>, _ camera: Camera,
                  _ constraint: AxisConstraint) -> Value?
}

// G 的時候按 X Y Z（鎖那一軸）或 ⇧X ⇧Y ⇧Z（排除那一軸，plane(i)）。ModalTransform 和 handle 共用。
enum AxisConstraint: Equatable { case free, axis(Int), plane(Int) }

extension SIMD3 where Scalar == Double {
    // 第 i 軸的單位向量：0 → X、1 → Y、2 → Z。
    static func axis(_ i: Int) -> Self {
        var e = Self.zero
        e[i] = 1
        return e
    }
}
