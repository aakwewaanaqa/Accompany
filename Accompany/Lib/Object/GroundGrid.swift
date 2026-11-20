//
//  GroundGrid.swift
//  Accompany
//

import SwiftUI

// y = 0 平面上的格線，x 軸那條畫紅色、z 軸那條畫藍色，跟 Unity 的 gizmo 一樣。
// 不是 Node，像 Unity Scene view 的格線一樣只是編輯器的輔助，直接給 World 坐標。
struct GroundGrid {
    var count   = 10      // 往正負各畫幾格
    var spacing = 10.0    // 每格多寬（World 單位）

    var lines: [LineSegment] {
        let extent = Double(count) * spacing
        let gray = Color.black.opacity(0.25)
        var result: [LineSegment] = []

        for i in -count...count where i != 0 {
            let t = Double(i) * spacing
            result.append(LineSegment(a: [t, 0, -extent].toCVec3(), b: [t, 0, extent].toCVec3(), color: gray))
            result.append(LineSegment(a: [-extent, 0, t].toCVec3(), b: [extent, 0, t].toCVec3(), color: gray))
        }
        result.append(LineSegment(a: [-extent, 0, 0].toCVec3(), b: [extent, 0, 0].toCVec3(), color: .red,  width: 1.5))
        result.append(LineSegment(a: [0, 0, -extent].toCVec3(), b: [0, 0, extent].toCVec3(), color: .blue, width: 1.5))
        return result
    }
}
