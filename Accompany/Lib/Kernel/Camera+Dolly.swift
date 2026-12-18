//
//  Camera+Dolly.swift
//  Accompany
//

import simd

extension Camera {
    /// 沿視線前後移動（觸控板捏合用）。factor > 1 = 往前：到 target 的視線深度變成 1/factor（張開兩倍 → 距離減半）。
    /// 往前不會比 minDist 更靠近 target，target 才不會跑進近剪裁平面。
    /// target 在相機後面（深度 ≤ minDist）→ 沒有比例可以參考，改用 minDist 當基準深度。回傳新的相機位置
    func dollied(factor: Double, target: CVec3<Space.World>, minDist: Double) -> CVec3<Space.World> {
        guard factor > 0, factor.isFinite else { return pos }
        let fwd   = forward.raw
        let depth = max(simd_dot(target.raw - pos.raw, fwd), minDist)   // target 沿視線的深度
        let moved = depth - max(depth / factor, minDist)                // 正 = 往前；往後不設上限
        return (pos.raw + fwd * moved).cv3()
    }
}
