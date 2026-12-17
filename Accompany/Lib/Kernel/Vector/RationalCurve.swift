//
//  RationalCurve.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/9.
//

struct RationalCurve {
    let p0 : CVec3<Space.Clip>
    let p1 : CVec3<Space.Clip>
    let p2 : CVec3<Space.Clip>
    let p3 : CVec3<Space.Clip>
    let samples : [CVec3<Space.Clip>]
    
    func tooNear (_ rc : RenderContext) -> Bool {
        p0.w < rc.camera.near ||
        p1.w < rc.camera.near ||
        p2.w < rc.camera.near ||
        p3.w < rc.camera.near
    }
    
    init(
        _ sampleCout : Int,
        _ p0 : CVec3<Space.Clip>,
        _ p1 : CVec3<Space.Clip>? = nil,
        _ p2 : CVec3<Space.Clip>? = nil,
        _ p3 : CVec3<Space.Clip>,
    ) {
        let p0 = p0
        let p1 = p1 ?? p0
        let p2 = p2 ?? p3
        let p3 = p3
        
        func getByFunc (_ t : Double) -> CVec3<Space.Clip> {
            var array = [p0, p1, p2, p3]
            while array.count > 1 {
                array = array.consMap(2) { slice -> CVec3<Space.Clip> in
                    let i0 = slice.startIndex
                    return slice[i0].lerp(slice[i0 + 1], t)   // x, y, w 三個一起 lerp
                }
            }
            return array.first!
        }
        
        var samples : [CVec3<Space.Clip>] = []
        let n = sampleCout <= 0 ? 1 : sampleCout
        for i in 0...n {
            let t = Double(i) / Double(n)
            let p = getByFunc(t)
            samples.append(p)
        }
        
        self.p0 = p0
        self.p1 = p1
        self.p2 = p2
        self.p3 = p3
        self.samples = samples
    }
}

extension RationalCurve {
    /// 一段 3D cubic（World）→ clip 空間的取樣點。兩個柄都沒有 = 直線，只取兩點。
    /// 有控制點在近裁面後面 → nil（整段不畫）；都在前面時凸包保證所有 sample 的 w > 0。
    /// 畫面和 SVG 輸出共用
    static func segment(
        _ camera : Camera,
        _ count  : Int,
        _ p0     : CVec3<Space.World>,
        _ p1     : CVec3<Space.World>?,
        _ p2     : CVec3<Space.World>?,
        _ p3     : CVec3<Space.World>
    ) -> [CVec3<Space.Clip>]? {
        func clip(_ p: CVec3<Space.World>) -> CVec3<Space.Clip> { camera.clip(camera.view(p)) }
        let straight = p1 == nil && p2 == nil
        let r = RationalCurve(straight ? 1 : count, clip(p0), p1.map(clip), p2.map(clip), clip(p3))
        guard ![r.p0, r.p1, r.p2, r.p3].contains(where: { $0.w < camera.near }) else { return nil }
        return r.samples
    }
}
