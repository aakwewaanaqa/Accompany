//
//  Stage+Move.swift
//  Accompany
//

import Foundation

/// 用數字移點（Anchor 面板的 X／Y／Z 欄位）。純函式：在 Repo.mutate／mutateIfChanged 裡呼叫
extension Stage {
    /// 選取點的中心（一個點 = 它自己）的第 axis 軸（0 = x、1 = y、2 = z）改成 value：
    /// 整組一起平移，相對位置不變（Blender 的 Median）。沒有點或值沒變 → false（不進 undo）
    mutating func moveCenter(_ ids: Set<UUID>, axis: Int, to value: Double) -> Bool {
        let indices = objects.indices.filter { ids.contains(objects[$0].id) && objects[$0] is AnchorObject }
        guard !indices.isEmpty, (0..<3).contains(axis), value.isFinite else { return false }

        let center = indices.map { (objects[$0] as! AnchorObject).pos.raw }.reduce(Vec3.zero, +) / Double(indices.count)
        let delta  = value - center[axis]
        guard delta != 0 else { return false }

        var shift = Vec3.zero
        shift[axis] = delta
        for i in indices {
            var a = objects[i] as! AnchorObject
            a.pos = (a.pos.raw + shift).cv3()
            objects[i] = a
        }
        return true
    }
}
