//
//  Curve3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/8.
//



struct Curve3 {
    struct Sample {
        let p            : Vec3
        let functional   : Double   // t
        let accArcLength : Double   // 從 p0 到這裡的累積弧長
    }

    let p0 : Vec3
    let p1 : Vec3
    let p2 : Vec3
    let p3 : Vec3
    let samples   : [Sample]
    let arcLength : Double

    init(_ p0 : Vec3, _ p1 : Vec3, _ p2 : Vec3, _ p3 : Vec3, _ sampleCount : Int) {
        self.p0 = p0
        self.p1 = p1
        self.p2 = p2
        self.p3 = p3

        // 取樣時順手累加弧長；用整數迴圈，保證 t = 1 一定取到
        let n      = Swift.max(sampleCount, 1)
        var result : [Sample] = []
        var acc    : Double   = 0
        for i in 0...n {
            let t = Double(i) / Double(n)
            let p = Curve3.getByFunc([p0, p1, p2, p3], t)
            if let last = result.last { acc += p.dist(last.p) }
            result.append(Sample(p: p, functional: t, accArcLength: acc))
        }
        self.samples   = result
        self.arcLength = acc
    }

    func getByFunc(_ t : Double) -> Vec3 {
        Curve3.getByFunc([p0, p1, p2, p3], t)
    }

    /// 依弧長取點：二分找到落在哪兩個 sample 之間，內插出 t 再求點
    func getByAccArc(_ accArcLength : Double) -> Vec3 {
        let target = accArcLength.clamp(0, arcLength)

        // 找第一個 accArcLength >= target 的 sample
        var lo = 0
        var hi = samples.count - 1
        while lo < hi {
            let mid = (lo + hi) / 2
            if samples[mid].accArcLength < target { lo = mid + 1 } else { hi = mid }
        }
        guard lo > 0 else { return samples[0].p }

        let a      = samples[lo - 1]
        let b      = samples[lo]
        let segLen = b.accArcLength - a.accArcLength
        // 退化曲線（四點重合）時 segLen = 0，避免除以 0
        let local  = segLen > 0 ? (target - a.accArcLength) / segLen : 0
        let t      = a.functional + (b.functional - a.functional) * local
        return getByFunc(t)
    }

    /// De Casteljau：每層相鄰兩點兩兩 lerp，縮到剩一點
    private static func getByFunc(_ pts : [Vec3], _ t : Double) -> Vec3 {
        var result = pts
        while result.count > 1 {
            result = result.consMap(2) { cons in
                let i0 = cons.startIndex
                let i1 = i0.advanced(by: 1)
                return cons[i0].lerp(cons[i1], t)
            }
        }
        return result[0]
    }
}

extension Double {
    func clamp(_ min : Double, _ max : Double) -> Double {
        let a = min > max ? max : min
        let b = min > max ? min : max
        return self < a ? a : self > b ? b : self
    }
}

extension Array {
    func consMap<T>(_ consCount : Int, _ iterator : (ArraySlice<Element>) -> T) -> [T] {
        var at              = 0
        var result : [T] = []
        while at + consCount <= count {
            let cons   = self[at..<at + consCount]
            let newVal = iterator(cons)
            result.append(newVal)
            at = at + 1
        }
        return result
    }
}
