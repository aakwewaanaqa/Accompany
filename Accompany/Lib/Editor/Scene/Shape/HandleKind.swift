//
//  HandleKind.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/9.
//

import simd

/// 把手的「長相＋約束」：只管「滑鼠 → 一個 World 位置」，不知道自己改的是誰。
/// 之後加 .plane(normal:) / .disc(axis:)
enum HandleKind : Hashable {
    case free                                 // 圓點：在垂直於相機視線、穿過 origin 的平面上自由拖
    case slider (axis   : CVec3<Space.World>) // 箭頭：鎖在穿過 origin 的那條軸上
    case plane  (normal : CVec3<Space.World>)
}

@MainActor
extension HandleKind {
    /// 滑鼠（Canvas）→ 約束後的 World 位置；求不出來（平面側對相機、軸正對相機）就 nil
    func solve(
        _ origin : CVec3<Space.World>,
        _ canv   : CVec2<Space.Canvas>,
        _ rc     : RenderContext
    ) -> CVec3<Space.World>? {
        switch self {
        case .free:
            // 平面法線 = 相機視線（不是「點 → 相機」）：透視下畫面邊緣的點也精確留在同一個平面，
            // 所以 f 把相機轉成正對某個平面後，拖曳和加點都會留在那個平面上
            return HandleKind.onPlane(origin, rc.camera.forward, canv, rc)
        case .slider(let axis):
            return HandleKind.onAxis(origin, axis, canv, rc)
        case .plane(let normal):
            return HandleKind.onPlane(origin, normal, canv, rc)
        }
    }

    /// 把軸投影到螢幕，游標沿螢幕上的軸方向投影出比例 t → origin + axis * t
    /// 所以 anchor 會剛好跟著游標走（跟縮放、視角無關）
    static func onAxis(
        _ origin : CVec3<Space.World>,
        _ axis   : CVec3<Space.World>,
        _ canv   : CVec2<Space.Canvas>,
        _ rc     : RenderContext
    ) -> CVec3<Space.World>? {
        guard
            let s0 = rc.siseon(origin).canv,
            let s1 = rc.siseon(origin + axis).canv
        else { return nil }
        let dir  = (s1 - s0).raw          // 軸在螢幕上的方向，長度 = 1 單位幾 px
        let len2 = dir.dot(dir)            // 長度平方（投影要除的是它，不是長度）
        guard len2 > 1e-6 else { return nil }   // 軸正對相機：螢幕上看不出方向，不動
        let t    = (canv.raw - s0.raw).dot(dir) / len2
        return origin + axis * t
    }

    /// 穿過 origin、法線 normal 的平面跟視線求交
    static func onPlane(
        _ origin : CVec3<Space.World>,
        _ normal : CVec3<Space.World>,
        _ canv   : CVec2<Space.Canvas>,
        _ rc     : RenderContext
    ) -> CVec3<Space.World>? {
        let plane = Plane(origin: origin.raw, normal: normal.raw)
        let ray   = rc.camera.ray(canv.cg.toProjection(rc.size))
        // 平面快要側對相機時，交點會飛到很遠，乾脆不動
        guard (ray.direction.normalized • normal.raw.normalized).abs > 0.05 else { return nil }
        return ray.intersect(plane)?.cv3()
    }
}
