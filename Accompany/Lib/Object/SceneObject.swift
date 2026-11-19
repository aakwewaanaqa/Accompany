//
//  SceneObject.swift
//  Accompany
//

import SwiftUI

// 一條 World 坐標的線段，就像 Unity 裡 Mesh 的一筆資料：只描述「是什麼」，不管怎麼畫。
struct LineSegment {
    var a     : CVec3<Space.World>
    var b     : CVec3<Space.World>
    var color : Color  = .black
    var width : Double = 1
}

// 場景裡的東西只交出幾何資料；相機、投影、裁切都交給 Viewport。
protocol SceneObject {
    var lines: [LineSegment] { get }
}
