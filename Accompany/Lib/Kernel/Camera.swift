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
        get { trans.pos.c3() }
        set { trans.pos = newValue.raw }
    }
    var rot : Quat {
        get { trans.rot }
        set { trans.rot = newValue }
    }
    
    var forward : CVec3<Space.World> {
        rot.forward.c3()
    }

    var right : CVec3<Space.World> {
        rot.right.c3()
    }

    var up : CVec3<Space.World> {
        rot.up.c3()
    }

    private var worldToViewRotationMtx : Vec4x4 {
        Vec4x4.rotationMtrx(rows: right.raw, up.raw, -forward.raw)
    }
    private var viewToWorldRotationMtx : Vec4x4 {
        worldToViewRotationMtx.transpose
    }
    
    var view : Vec4x4 {
        worldToViewRotationMtx * Vec4x4.translationMtrx(-pos.raw)
    }

    func toView(_ p: CVec3<Space.World>) -> CVec3<Space.View> {
        view.transformPoint(p.raw).c3(Space.View.self)
    }

    func toProjection(_ v: CVec3<Space.View>) -> CVec2<Space.Projection>? {
        let depth = -v.z
        guard depth > 0 else { return nil }
        return Vec2(x: focal * v.x / depth, y: -focal * v.y / depth).c2()
    }

    func toCanvasCG(_ p: CVec3<Space.World>, _ size: CGSize) -> CGPoint? {
        let v = toView(p)
        return -v.z > near ? toProjection(v)?.toCanvas(size).toCG() : nil
    }

    func ray(_ p: CVec2<Space.Projection>) -> Ray {
        Ray(origin: pos.raw,
            direction: forward.raw + right.raw * (p.x / focal) - up.raw * (p.y / focal))
    }
}

extension Camera {
    mutating func orbit(target: CVec3<Space.World>, delta: Double) {
        let t      = [target.x, 0, target.z].toCVec3(Space.World.self)
        let p      = [pos.x, 0, pos.z].toCVec3(Space.World.self)
        let vec    = p - t
        let circum = 2 * Double.pi * vec.length
        let degree = Degree(rad: delta / circum * 2 * Double.pi)
        let newPos =
            Quat.angleAxis(degree, [0, 1, 0].toVec3())
            .matrix.c4(Space.World.self, Space.World.self)
            .transformDirection(vec)
            .raw + t.raw
        
        self.pos    = [newPos.x, trans.pos.y, newPos.z].toCVec3()
        self.rot    = Quat.lookAt(trans.pos, target.raw)
    }
}
