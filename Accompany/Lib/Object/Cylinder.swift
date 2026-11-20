//
//  Cylinder.swift
//  Accompany
//

import SwiftUI

// 底面圓心在 Model 原點的實心圓柱：側面 segments 個四邊形 + 上下兩個蓋子。純色填滿，邊框交給 Viewport 找輪廓。
struct Cylinder: SceneObject {
    var radius   = 20.0
    var height   = 40.0
    var segments = 32     // 圓切幾段
    var color    = Color(hex: 0xE8A87C)
    var stroke   = Color.black
    var strokeWidth = 1.5

    var faces: [Face<Space.Model>] {
        // 第 i 個圓周點，y 是高度。角度從 +X 轉向 +Z。i 取餘數，最後一點才會跟第 0 點完全相同，邊才接得起來。
        func ring(_ i: Int, _ y: Double) -> CVec3<Space.Model> {
            let a = 2 * Double.pi * Double(i % segments) / Double(segments)
            return [radius * cos(a), y, radius * sin(a)].toCVec3()
        }
        // 角度遞增的順序從上面看是順時針（+X 轉向 +Z），所以頂蓋要反過來排，底蓋照排。
        var result: [Face<Space.Model>] = (0..<segments).map { i in
            Face(points: [ring(i, 0), ring(i, height), ring(i + 1, height), ring(i + 1, 0)], color: color, stroke: stroke, strokeWidth: strokeWidth)
        }
        result.append(Face(points: (0..<segments).reversed().map { ring($0, height) }, color: color, stroke: stroke, strokeWidth: strokeWidth))
        result.append(Face(points: (0..<segments).map { ring($0, 0) }, color: color, stroke: stroke, strokeWidth: strokeWidth))
        return result
    }
}
