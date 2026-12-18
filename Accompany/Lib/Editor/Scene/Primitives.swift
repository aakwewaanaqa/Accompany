//
//  Primitives.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

enum Primitives {
    @MainActor
    static func curve(_ hidden : Bool, _ p0 : CVec3<Space.World>, _ p3 : CVec3<Space.World>) -> [any StageObject] {
        let ap0 = AnchorObject(hidden, p0.raw)
        let ap3 = AnchorObject(hidden, p3.raw)
        let (ap1, ap2) : (AnchorObject, AnchorObject) = {
            let p0ToP3 = p3 - p0
            let mid = p0 + p0ToP3 * 0.5 + [0, -25, 0]
            let p1  = p0.lerp(mid, 0.5) + [0, -10, 0]
            let p2  = p3.lerp(mid, 0.5) + [0, -10, 0]
            let ap1 = AnchorObject(hidden, p1.raw)
            let ap2 = AnchorObject(hidden, p2.raw)
            return (ap1, ap2)
        }()
        
        let curveA = CurveAnchorObject(editorHidden: hidden, current: ap0.idh, forth: ap1.idh)
        let curveB = CurveAnchorObject(editorHidden: hidden, current: ap3.idh, back: ap2.idh)
        // 兩點的曲線 = 鎖兩點的 path
        let shape = ShapePath(editorHidden: hidden, name: "new curve", points: [curveA.idh, curveB.idh], pointLimit: 2)
        
        return [
            ap0, ap1, ap2, ap3,
            curveA, curveB,
            shape
        ]
    }
    
    /// 線段 = 鎖兩點、沒有柄的 path
    @MainActor
    static func segment(_ a: CVec3<Space.World>, _ b: CVec3<Space.World>, name: String = "new line") -> [any StageObject] {
        let pa = AnchorObject(a.raw), pb = AnchorObject(b.raw)
        let ca = CurveAnchorObject(current: pa.idh), cb = CurveAnchorObject(current: pb.idh)
        return [pa, pb, ca, cb, ShapePath(name: name, points: [ca.idh, cb.idh], pointLimit: 2)]
    }

    /// 示範用的 4 點 path（暫時：加點工具做好前，先用 ＋ 按鈕產生來看）。
    /// 第 2 點有前後兩個柄 → 兩邊是曲線；其他段是直線
    @MainActor
    static func path() -> [any StageObject] {
        let p : [AnchorObject] = [[-40, 0, 0], [-10, 30, 10], [20, 0, 20], [40, 30, -10]].map { AnchorObject($0) }
        let back  = AnchorObject([-25, 40, 10])
        let forth = AnchorObject([  5, 20, 10])
        let cas = [
            CurveAnchorObject(current: p[0].idh),
            CurveAnchorObject(current: p[1].idh, back: back.idh, forth: forth.idh),
            CurveAnchorObject(current: p[2].idh),
            CurveAnchorObject(current: p[3].idh),
        ]
        let path = ShapePath(points: cas.map(\.idh))
        return p + [back, forth] + cas + [path]
    }

    /// 新 Stage 的預設內容：格線＋三軸（都是參數型 shape，存檔只佔一筆）
    @MainActor
    static var stagePrimitives : [any StageObject] {
        [GridShape(editorHidden: true), AxisShape(editorHidden: true)]
    }
}
