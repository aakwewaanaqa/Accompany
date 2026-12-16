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
        let shape = ShapeCurve(editorHidden: hidden, anchorA: curveA.idh, anchorB: curveB.idh)
        
        return [
            ap0, ap1, ap2, ap3,
            curveA, curveB,
            shape
        ]
    }
    
    /// 新 Stage 的預設內容：格線＋三軸（都是參數型 shape，存檔只佔一筆）
    @MainActor
    static var stagePrimitives : [any StageObject] {
        [GridShape(editorHidden: true), AxisShape(editorHidden: true)]
    }
}
