//
//  Camera.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import Foundation
import simd

struct Camera {
    var yaw     : Double = 0
    var pitch   : Double = 0
    var pos     : CVec3<Space.World> = [0, 0, 1000].toCVec3()
    var distance: Double = 1000
    var focal   : Double = 1000
    var near    : Double = 1      // 比這個還近的點不畫，避免除以接近 0 的深度
    
    // yaw 為正往右轉、pitch 為正抬頭（NED 的直覺），結果轉成 World 坐標。
    var forward : CVec3<Space.World> {
        CVec3<Space.NED>.forward(yaw: yaw, pitch: pitch).toGL
    }
    
    var target : CVec3<Space.World> {
        pos + forward * distance
    }

    // 世界的上方：RealityKit 慣例是 +Y。拿來算出水平的 right，相機就不會側翻。
    // pitch 到 ±90° 時 forward 跟它平行，cross 會變成 0，所以 pitch 要限制在 ±90° 以內。
    static let worldUp = Vec3(0, 1, 0)

    var right : CVec3<Space.World> {
        simd_normalize(forward.raw.cross(Camera.worldUp)).toCVec3()
    }

    var up : CVec3<Space.World> {
        right.raw.cross(forward.raw).toCVec3()
    }

    // World → View = R · T(−pos)：先換原點，再換軸。
    // 第三個 row 放 −forward，View 才會跟 World 一樣是右手系、相機往 −Z 看。
    var view : Vec4x4 {
        Vec4x4.rotation(rows: right.raw, up.raw, -forward.raw) * Vec4x4.translation(-pos.raw)
    }

    func toView(_ p: CVec3<Space.World>) -> CVec3<Space.View> {
        (view * p.raw.xyzw()).toCVec3(Space.View.self)
    }

    // View → 螢幕：透視除法，再把 y 翻成往下。點在相機後面或太靠近相機時回傳 nil。
    func project(_ v: CVec3<Space.View>) -> CGPoint? {
        let depth = -v.z
        guard depth > near else { return nil }
        return CGPoint(x: focal * v.x / depth, y: -focal * v.y / depth)
    }
}
