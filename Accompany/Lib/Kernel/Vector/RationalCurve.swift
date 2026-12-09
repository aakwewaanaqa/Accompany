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
