//
//  Quaternion.swift
//  Accompany
//

import simd
typealias Quat = simd_quatd
extension Quat {
    static var identity: Quat { Quat(ix: 0, iy: 0, iz: 0, r: 1) }
    
    // 跟 lookAt 同一套慣例：往 -Z 看（RealityKit），不是 Unity 的 +Z。
    var forward : Vec3 { self <* [0, 0, -1] }
    var back    : Vec3 { -(self <* [0, 0, -1]) }
    var right   : Vec3 { self <* [1, 0, 0] }
    var left    : Vec3 { -(self <* [1, 0, 0]) }
    var up      : Vec3 { self <* [0, 1, 0] }

    // Unity 的 Quaternion.AngleAxis：右手定則，大拇指指 axis，四指彎的方向是正角度。
    static func angleAxis(_ angle: Degree, _ axis: Vec3) -> Quat {
        Quat(angle: angle.radian, axis: simd_normalize(axis))
    }
    
    static func lookAt(_ pos: Vec3, _ target: Vec3, _ up: Vec3 = Vec3(0, 1, 0)) -> Quat {
        let f = simd_normalize(target - pos)          // 要看的方向
        let r = simd_normalize(simd_cross(f, up))     // 水平的右方
        let u = simd_cross(r, f)                      // 真正的上方
        // 三個 column = 物體本身的 +X、+Y、+Z 轉到世界後的方向；-Z 要對到 f，所以 +Z 放 -f
        return Quat(simd_double3x3(columns: (r, u, -f)))
    }
    
    // Unity 的 Quaternion.Euler：先繞 Z、再繞 X、最後繞 Y（都是繞世界軸）。
    static func euler(_ x: Degree, _ y: Degree, _ z: Degree) -> Quat {
        angleAxis(y, [0, 1, 0]) * angleAxis(x, [1, 0, 0]) * angleAxis(z, [0, 0, 1])
    }

    // Unity 的 q * v：把向量轉過去。q1 * q2 則是先轉 q2 再轉 q1（跟矩陣一樣從右邊讀）。
    static func <* (q: Quat, v: Vec3) -> Vec3 { q.act(v) }

    var matrix: Vec4x4 { Vec4x4(self) }

    // Unity 的 Quaternion.Slerp：t = 0 是 self、t = 1 是 to，走最短的那條弧。
    func slerp(_ to: Quat, _ t: Double) -> Quat { simd_slerp(self, to, t) }
}
