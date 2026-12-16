//
//  Color.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import SwiftUI

extension [Double] {
    func toCColor() -> CColor {
        precondition(count >= 3, "toCColor needs at least 3 elements, got \(count).")
        return switch self.count {
        case 3: CColor(raw: Vec4(self[0], self[1], self[2], 1.0))   // 沒給 alpha 就是不透明，跟 Unity 的 new Color(r, g, b) 一樣
        case 4: CColor(raw: Vec4(self[0], self[1], self[2], self[3]))
        case _ where self.count >= 4: CColor(raw: Vec4(self[0], self[1], self[2], self[3]))
        default: fatalError()
        }
    }
}

struct HueCrown {
    static let white = [1, 1, 1, 1].toCColor()
    static let red   = [1, 0, 0, 1].toCColor()
    static let green = [0, 1, 0, 1].toCColor()
    static let blue  = [0, 0, 1, 1].toCColor()
    static let black = [0, 0, 0, 1].toCColor()
    
    static let list = [
        red,
        [1, 1, 0].toCColor(),
        green,
        [0, 1, 1].toCColor(),
        blue,
        [1, 0, 1].toCColor(),
    ]

    // 皇冠上的點 → 角度。a、b 是那條邊的兩端，t 是從 a 往 b 走了多遠（0…1）。
    static func hue(from a: CColor, to b: CColor, t: Double) -> Degree? {
        guard let i = list.firstIndex(where: { $0.sameRGB(a) }),
              let j = list.firstIndex(where: { $0.sameRGB(b) }) else { return nil }
        let n = list.count
        let step : Double = j == (i + 1) % n     ?  1    // b 在 a 的下一格：角度變大
                          : j == (i + n - 1) % n ? -1    // b 在 a 的上一格：角度變小
                          :                         0    // a == b：剛好在頂點上（平手）
        return (60 * (Double(i) + step * t)).repeating(360)
    }
    
    static func color(_ d: Degree) -> CColor {
        let pos     = d.repeating(360).degree / 360 * Double(list.count)   // 第幾格，帶小數：30° → 0.5
        let curIdx  = Int(pos)                                            // 整數部分 → index（pos ≥ 0，截斷就是 floor）
        let t       = pos - Double(curIdx)                                // 小數部分 → t
        let nextIdx = (curIdx + 1) % list.count
        return list[curIdx].lerp(list[nextIdx], t)
    }
}

struct CColor : Equatable, Hashable, Codable {
    var raw : Vec4 = Vec4()
    
    var r : Double { raw.x }
    var g : Double { raw.y }
    var b : Double { raw.z }
    var a : Double { raw.w }
    
    var hsv : Hsv {
        get {
            let h : Degree = crownHue ?? 0                  // 灰色沒有色相，先當 0
            let s : Double = maxV3 == 0 ? 0 : d / maxV3
            let v : Double = maxV3
            return Hsv(h: h, s: s, v: v, a: a)
        }
        set {
            let p   = HueCrown.color(newValue.h)
            let rgb = (HueCrown.white + (p - HueCrown.white) * newValue.s) * newValue.v
            raw     = Vec4(rgb.r, rgb.g, rgb.b, newValue.a)
        }
    }

    // HSL 跟 HSV 共用同一頂皇冠，只是亮度定義不同：L 是 max 和 min 的中點。
    // 兩邊 set 其實都是 rgb = min + d * p（p 是皇冠上的純色），差在 min 和 d 怎麼從參數算出來。
    var hsl : Hsl {
        get {
            let h : Degree = crownHue ?? 0                  // 灰色沒有色相，先當 0
            let l : Double = (maxV3 + minV3) / 2
            let s : Double = d == 0 ? 0 : d / (1 - abs(2 * l - 1))   // 這個亮度下 d 最多能多大
            return Hsl(h: h, s: s, l: l, a: a)
        }
        set {
            let p   = HueCrown.color(newValue.h)
            let d   = (1 - abs(2 * newValue.l - 1)) * newValue.s
            let min = newValue.l - d / 2
            let rgb = HueCrown.white * min + p * d
            raw     = Vec4(rgb.r, rgb.g, rgb.b, newValue.a)
        }
    }

    var color : Color    { Color(cgColor: CGColor(red: r, green: g, blue: b, alpha: a)) }
    var xyz   : Vec3     { Vec3(r, g, b) }
    var xyzw  : Vec4     { raw }
    var array : [Double] { raw.array }
}

extension CColor {
    // 皇冠是 RGB 立方體上的幾何，alpha 不算數；加減時 alpha 會歪掉，所以不用 ==。
    func sameRGB(_ o: CColor) -> Bool { xyz == o.xyz }

    func lerp(_ next: CColor, _ t: Double) -> CColor {
        self * (1 - t) + next * t
    }
    
    static func + (a: CColor, b: CColor) -> CColor {
        CColor(raw: a.raw + b.raw)
    }
    static func - (a: CColor, b: CColor) -> CColor {
        CColor(raw: a.raw - b.raw)
    }
    static func * (a: CColor, b: Double) -> CColor {
        CColor(raw: a.raw * b)
    }
    static func / (a: CColor, b: Double) -> CColor {
        CColor(raw: a.raw / b)
    }
}

extension CColor {
    var maxV3    : Double { Swift.max(r, g ,b) }
    var minV3    : Double { Swift.min(r, g ,b) }
    var maxMask3 : CColor { raw.xyz.array.map({ $0 == maxV3 ? 1.0 : 0.0 }).toCColor() }
    var minMask3 : CColor { raw.xyz.array.map({ $0 == minV3 ? 1.0 : 0.0 }).toCColor() }
    var midV3    : Double { r + g + b - maxV3 - minV3 }

    // 顏色推到皇冠上之後所在的那條邊：
    // from = 只有 max 那格是 1 的頂點，to = 除了 min 那格都是 1 的頂點。灰色沒有邊。
    var crownEdge : (from: CColor, to: CColor)? {
        d == 0 ? nil : (maxMask3, [1, 1, 1].toCColor() - minMask3)
    }

    var crownHue : Degree? {
        guard let edge = crownEdge else { return nil }
        return HueCrown.hue(from: edge.from, to: edge.to, t: (midV3 - minV3) / d)
    }

    private var d : Double { maxV3 - minV3 }    
}
