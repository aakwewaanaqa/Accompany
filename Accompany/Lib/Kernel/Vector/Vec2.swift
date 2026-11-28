//
//  Vec2.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

import Foundation
import simd

typealias Vec2 = SIMD2<Double>
extension Vec2 {
    func dot   (_ other: Vec2)            -> Double   { simd_dot(self, other) }
    var  length                            : Double   { simd_length(self) }
    func xyz   (_ z: Double)              -> Vec3     { Vec3(self.x, self.y, z) }
    func xyzw  (_ z: Double, _ w: Double) -> Vec4     { Vec4(self.x, self.y, z, w) }
    var  array                             : [Double] { [x, y] }
    var  cg                                : CGPoint  { CGPoint(x: x, y: y) }
    
    func c2<S>(_ space: S.Type = S.self) -> CVec2<S> {
        CVec2<S>(raw: self)
    }
    func c3<S>(_ space: S.Type = S.self, _ z: Double = 0) -> CVec3<S> {
        CVec3<S>(raw: Vec3(self.x, self.y, z))
    }
    func c4<S>(_ space: S.Type = S.self, _ z: Double = 0, _ w: Double = 1) -> CVec4<S> {
        CVec4<S>(raw: Vec4(self.x, self.y, z, w))
    }
    
}

extension Array<Double> {
    func toVec2() -> Vec2 {
        precondition(count >= 2, "toVec2 needs at least 2 elements, got \(count).")
        return Vec2(self[0], self[1])
    }
    func toCVec2<S>(_ space: S.Type = S.self) -> CVec2<S> {
        precondition(count >= 2, "toCVec2 needs at least 2 elements, got \(count).")
        return Vec2(self[0], self[1]).c2()
    }
}
