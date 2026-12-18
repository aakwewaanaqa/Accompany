//
//  Primitives.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import simd

/// 新物件的形狀。全部都是 ShapePath（線段、曲線是鎖兩點的 path）。
/// 位置用一個「畫板」描述：中心、右方、上方、大小 → ＋ 選單傳相機的右／上，新物件就正對相機
enum Primitives {
    /// 畫板：center 是中心，right／up 是單位向量，size 是大約的半寬
    struct Frame {
        var center : CVec3<Space.World>
        var right  : CVec3<Space.World>
        var up     : CVec3<Space.World>
        var size   : Double

        /// 畫板上的點：x、y 以 size 為單位
        func at(_ x: Double, _ y: Double) -> CVec3<Space.World> {
            center + right * (x * size) + up * (y * size)
        }
    }

    /// 線段 = 鎖兩點、沒有柄的 path
    @MainActor
    static func segment(_ a: CVec3<Space.World>, _ b: CVec3<Space.World>, name: String = "new line") -> [any StageObject] {
        let pa = AnchorObject(a.raw), pb = AnchorObject(b.raw)
        let ca = CurveAnchorObject(current: pa.idh), cb = CurveAnchorObject(current: pb.idh)
        return [pa, pb, ca, cb, ShapePath(name: name, points: [ca.idh, cb.idh], pointLimit: 2)]
    }

    /// 橫的線段
    @MainActor
    static func line(_ f: Frame) -> [any StageObject] {
        segment(f.at(-1, 0), f.at(1, 0))
    }

    /// 往上拱的一條曲線（鎖兩點，兩端各一根柄）
    @MainActor
    static func curve(_ f: Frame) -> [any StageObject] {
        let p0 = AnchorObject(f.at(-1, 0).raw), p3 = AnchorObject(f.at(1, 0).raw)
        let p1 = AnchorObject(f.at(-0.5, 0.8).raw), p2 = AnchorObject(f.at(0.5, 0.8).raw)
        let a  = CurveAnchorObject(current: p0.idh, forth: p1.idh)
        let b  = CurveAnchorObject(current: p3.idh, back: p2.idh)
        return [p0, p1, p2, p3, a, b, ShapePath(name: "new curve", points: [a.idh, b.idh], pointLimit: 2)]
    }

    /// 圓：4 個點的封閉 path，每點一對共線等長的柄（標準的 4 段 cubic 近似圓）
    @MainActor
    static func circle(_ f: Frame) -> [any StageObject] {
        let k = 0.5522847498   // 4·(√2−1)/3：柄長／半徑
        var objs : [any StageObject] = []
        var cas  : [IdH<CurveAnchorObject>] = []
        // 從右邊開始逆時針：右、上、左、下。切線方向 = 逆時針轉 90°
        for (x, y) in [(1.0, 0.0), (0, 1), (-1, 0), (0, -1)] {
            let (tx, ty) = (-y, x)
            let p     = AnchorObject(f.at(x, y).raw)
            let back  = AnchorObject(f.at(x - tx * k, y - ty * k).raw)
            let forth = AnchorObject(f.at(x + tx * k, y + ty * k).raw)
            let ca    = CurveAnchorObject(current: p.idh, back: back.idh, forth: forth.idh)
            objs += [p, back, forth, ca]
            cas.append(ca.idh)
        }
        return objs + [ShapePath(name: "new circle", points: cas, closed: true)]
    }

    /// 新 Stage 的預設內容：格線＋三軸（都是參數型 shape，存檔只佔一筆）
    @MainActor
    static var stagePrimitives : [any StageObject] {
        [GridShape(editorHidden: true), AxisShape(editorHidden: true)]
    }
}
