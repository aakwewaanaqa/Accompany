//
//  Camera.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import Foundation
import simd

struct Camera {
    // 預設從右前上方斜看原點：pos = −forward × distance。
    var yaw      : Degree = 315    // = -45°，往左轉 45°
    var pitch    : Degree = -180 / 6
    var pos      : CVec3<Space.World> = [122.5, 100, 122.5].toCVec3()
    var distance : Double = 200
    var focal    : Double = 1000
    var near     : Double = 1      // 比這個還近的點不畫，避免除以接近 0 的深度
    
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
        simd_normalize(forward.raw.cross(Camera.worldUp)).c3()
    }

    var up : CVec3<Space.World> {
        right.raw.cross(forward.raw).c3()
    }

    private var worldToViewRotationMtx : Vec4x4 {
        Vec4x4.rotationMtrx(rows: right.raw, up.raw, -forward.raw)
    }
    private var viewToWorldRotationMtx : Vec4x4 {
        worldToViewRotationMtx.transpose
    }
    
    // World → View = R · T(−pos)：先換原點，再換軸。
    // 第三個 row 放 −forward，View 才會跟 World 一樣是右手系、相機往 −Z 看。
    var view : Vec4x4 {
        worldToViewRotationMtx * Vec4x4.translationMtrx(-pos.raw)
    }

    func toView(_ p: CVec3<Space.World>) -> CVec3<Space.View> {
        view.transformPoint(p.raw).c3(Space.View.self)
    }

    /// View -> Screen # 注意是以螢幕中心為座標的點
    ///
    /// - Parameter v: v description
    /// - Returns: 螢幕上的座標
    func toProjection(_ v: CVec3<Space.View>) -> CVec2<Space.Projection>? {
        let depth = -v.z
        guard depth > 0 else { return nil }
        return Vec2(x: focal * v.x / depth, y: -focal * v.y / depth).c2()
    }

    // World → 畫布像素，toView → project → toCanvasPoint 一次走完。比 near 還近的點不畫。
    func toCanvasCG(_ p: CVec3<Space.World>, _ size: CGSize) -> CGPoint? {
        let v = toView(p)
        return -v.z > near ? toProjection(v)?.toCanvas(size).toCG() : nil
    }

    // project 反過來：螢幕上的點 → 從相機射出去的 World 射線，View space 的 (x, −y, −focal)。
    func ray(_ p: CVec2<Space.Projection>) -> Ray {
        Ray(origin: pos.raw,
            direction: forward.raw + right.raw * (p.x / focal) - up.raw * (p.y / focal))
    }
}

extension Camera {
    mutating func fly(_ dir: CVec3<Space.View>,_ dt: Double) {
        pos += (viewToWorldRotationMtx.transformDirection(dir.raw) * dt).c3(Space.World.self)
    }
    
    mutating func look(dYaw: Degree, dPitch: Degree) {
        yaw   = (yaw + dYaw).repeating(360)
        pitch = (pitch + dPitch).clamp(-89, 89)
    }
}
