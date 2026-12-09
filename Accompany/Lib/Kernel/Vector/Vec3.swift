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
    var  xz                     : Vec2   { [x, z] }
    var  array                  : [Double] { [x, y, z] }
    var  normalized             : Vec3   { simd_normalize(self) }
    
    func cv3<S>(_ space: S.Type = S.self) -> CVec3<S> {
        CVec3<S>(raw: self)
    }
    func cv4<S>(_ space: S.Type = S.self, _ w: Double = 1) -> CVec4<S> {
        CVec4<S>(raw: Vec4(self.x, self.y, self.z, w))
    }
    
    func lerp(_ target : Vec3, _ t : Double) -> Vec3 {
        self * (1 - t) + target * (t)
    }
    
    func dist(_ target : Vec3) -> Double {
        (self - target).length
    }
    
    static func • (_ a : Vec3, _ b : Vec3) -> Double {
        return a.dot(b)
    }
}

extension [Double] {
    func v3() -> Vec3 {
        precondition(count >= 3, "toVec3 needs at least 3 elements, got \(count).")
        return Vec3(self[0], self[1], self[2])
    }
}
