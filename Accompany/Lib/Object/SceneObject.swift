//
//  SceneObject.swift
//  Accompany
//

import SwiftUI
import simd

// 一條 World 坐標的線段，就像 Unity 裡 Mesh 的一筆資料：只描述「是什麼」，不管怎麼畫。
struct LineSegment {
    var a     : CVec3<Space.World>
    var b     : CVec3<Space.World>
    var color : Color  = .black
    var width : Double = 1
}

// 一個平面多邊形。從外面看點要逆時針排（右手定則），法線才會朝外，背面才剔得掉。
// S 標記點在哪個空間：物件交出 Model，Viewport 乘上 Node 的矩陣變成 World。
struct Face<S> {
    var points      : [CVec3<S>]
    var color       : Color  = .white
    var stroke      : Color  = .black
    var strokeWidth : Double = 1.5

    var normal : Vec3 {
        simd_normalize((points[1] - points[0]).raw.cross((points[2] - points[0]).raw))
    }
    var center : CVec3<S> {
        (points.dropFirst().reduce(points[0], +)) * (1 / Double(points.count))
    }
}

extension Face where S == Space.Model {
    // 只有平移和旋轉，法線不會歪，直接重算就好（有非等比縮放才要用 inverse transpose）。
    func toWorld(_ m: CVec4x4<Space.Model, Space.World>) -> Face<Space.World> {
        Face<Space.World>(points: points.map { m.transformPoint($0) },
                          color: color, stroke: stroke, strokeWidth: strokeWidth)
    }
}

// 場景裡的東西只交出 Model space 的幾何資料；放在哪、轉多少交給 Node，相機、投影、裁切交給 Viewport。
protocol SceneObject {
    var faces: [Face<Space.Model>] { get }
}
