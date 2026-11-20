//
//  Vec3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

// 坐標系：RealityKit 慣例（右手系、Y-up）
//   +X 往右、+Y 往上、+Z 朝向觀看者，相機往 −Z 看
// 2D（Leaf、Canvas、SVG）是 y 往下：進 3D 時在 Placement 翻轉，出 3D 時在 project 翻轉。

import Foundation
import simd
typealias Vec3 = SIMD3<Double>
extension Vec3 {
    func dot   (_ other: Vec3) -> Double { simd_dot(self, other) }
    func cross (_ other: Vec3) -> Vec3   { simd_cross(self, other) }
    var  length                 : Double { simd_length(self) }
    func xyzw  (_ w: Double)   -> Vec4   { Vec4(self.x, self.y, self.z, w) }
    var  array                  : [Double] { [x, y, z] }
    
    func toCVec3<S>(_ space: S.Type = S.self) -> CVec3<S> {
        CVec3<S>(raw: self)
    }
    func toCVec4<S>(_ space: S.Type = S.self, _ w: Double = 1) -> CVec4<S> {
        CVec4<S>(raw: Vec4(self.x, self.y, self.z, w))
    }
}

struct CVec3<S> {
    var raw : Vec3
    var x   : Double { self.raw.x }
    var y   : Double { self.raw.y }
    var z   : Double { self.raw.z }
    
    static func + (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw + b.raw).toCVec3()
    }
    static func += (a: inout CVec3<S>, b: CVec3<S>) -> Void {
        a = (a.raw + b.raw).toCVec3()
    }
    static func - (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw - b.raw).toCVec3()
    }
    static func * (a: CVec3<S>, b: Double) -> CVec3<S> {
        (a.raw * b).toCVec3()
    }
}

extension CVec3 where S == Space.NED {
    // ① yaw 為正往右轉、pitch 為正抬頭
    static func forward(yaw: Degree, pitch: Degree) -> CVec3<Space.NED> {
        [pitch.fCos() * yaw.fCos(), pitch.fCos() * yaw.fSin(), -pitch.fSin()].toCVec3(Space.NED.self)
    }

    // ② 只做軸的對應：x = E, y = −D, z = −N
    var toGL: CVec3<Space.World> {
        let (n, e, d) = (raw.x, raw.y, raw.z)
        return [e, -d, -n].toCVec3(Space.World.self)
    }
}

extension Array<Double> {
    func toVec3() -> Vec3 {
        precondition(count >= 3, "toVec3 needs at least 3 elements, got \(count).")
        return Vec3(self[0], self[1], self[2])
    }
    func toCVec3<S>(_ space: S.Type = S.self) -> CVec3<S> {
        precondition(count >= 3, "toCVec3 needs at least 3 elements, got \(count).")
        return Vec3(self[0], self[1], self[2]).toCVec3()
    }
}
