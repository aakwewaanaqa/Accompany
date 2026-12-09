//
//  Camera.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import Foundation
import simd

struct Camera {

    var focal : Double = 1000
    // near clipping
    var near  : Double = 1
    var trans : Transform = Transform(
        pos : [122.5, 100, 122.5],
        rot : Quat.lookAt([122.5, 100, 122.5], [0, 0, 0])
    )
    var pos : CVec3<Space.World> {
        get { trans.pos.cv3() }
        set { trans.pos = newValue.raw }
    }
    var rot : Quat {
        get { trans.rot }
        set { trans.rot = newValue }
    }
    
    var forward : CVec3<Space.World> {
        rot.forward.cv3()
    }

    var right : CVec3<Space.World> {
        rot.right.cv3()
    }

    var up : CVec3<Space.World> {
        rot.up.cv3()
    }

    private var worldToViewRotationMtx : Vec4x4 {
        Vec4x4.rotationMtrx(rows: right.raw, up.raw, -forward.raw)
    }
    private var viewToWorldRotationMtx : Vec4x4 {
        worldToViewRotationMtx.transpose
    }
    
    var viewMtrx : Vec4x4 {
        worldToViewRotationMtx * Vec4x4.translationMtrx(-pos.raw)
    }

    func view(_ p: CVec3<Space.World>) -> CVec3<Space.View> {
        viewMtrx.transformPoint(p.raw).cv3(Space.View.self)
    }
    
    func clip(_ v : CVec3<Space.View>) -> CVec3<Space.Clip> {
        let w =  v.depth
        let x =  focal * v.x
        let y = -focal * v.y
        return [x, y, w].cv3()
    }

    func proj(_ v : CVec3<Space.Clip>) -> CVec2<Space.Projection>? {
        guard v.w >= near else { return nil }
        return [v.x / v.w, v.y / v.w].cv2()
    }

    func ray(_ p: CVec2<Space.Projection>) -> Ray {
        Ray(origin: pos.raw,
            direction: forward.raw + right.raw * (p.x / focal) - up.raw * (p.y / focal))
    }
}

extension Camera {
    /// FPS 式原地轉頭：yaw 繞世界 Y（不會歪頭），pitch 繞自己的右軸。
    /// 抬頭／低頭快到垂直就不轉 pitch，不然會翻過去。
    mutating func look(yaw: Degree, pitch: Degree) {
        let yawed   = Quat.angleAxis(yaw, [0, 1, 0]) * rot
        let pitched = yawed * Quat.angleAxis(pitch, [1, 0, 0])
        rot = abs(pitched.forward.y) < 0.99 ? pitched : yawed
    }

    mutating func orbit(target: CVec3<Space.World>, delta: Double) {
        let t      = [target.x, 0, target.z].cv3(Space.World.self)
        let p      = [pos.x, 0, pos.z].cv3(Space.World.self)
        let vec    = p - t
        let circum = 2 * Double.pi * vec.length
        let degree = Degree(rad: delta / circum * 2 * Double.pi)
        let newPos =
            Quat.angleAxis(degree, [0, 1, 0].v3())
            .matrix.c4(Space.World.self, Space.World.self)
            .transformDirection(vec)
            .raw + t.raw
        
        self.pos    = [newPos.x, trans.pos.y, newPos.z].cv3()
        self.rot    = Quat.lookAt(trans.pos, target.raw)
    }
}
