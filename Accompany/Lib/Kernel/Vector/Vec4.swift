//
//  Vec4.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import simd
typealias Vec4 = simd_double4
extension Vec4 {
    func dot   (_ other: Vec4) -> Double { return simd_dot(self, other) }
    var  length                 : Double { return simd_length(self) }
    var  xyz                    : Vec3   { Vec3(x, y, z) }
    var  array                  : [Double] { [x, y, z, w] }
    
    func toCVec3<S>(_ space: S.Type = S.self) -> CVec3<S> {
        CVec3<S>(raw: Vec3(self.x, self.y, self.z))
    }
    func toCVec4<S>(_ space: S.Type = S.self) -> CVec4<S> {
        CVec4<S>(raw: self)
    }
}

struct CVec4<S> {
    var raw : Vec4
    var x   : Double { self.raw.x }
    var y   : Double { self.raw.y }
    var z   : Double { self.raw.z }
    var w   : Double { self.raw.w }
    
    static func + (a: CVec4<S>, b: CVec4<S>) -> CVec4<S> {
        (a.raw + b.raw).toCVec4()
    }
    static func - (a: CVec4<S>, b: CVec4<S>) -> CVec4<S> {
        (a.raw - b.raw).toCVec4()
    }
    static func * (a: CVec4<S>, b: Double) -> CVec4<S> {
        (a.raw * b).toCVec4()
    }
}

extension Array<Double> {
    func toVec4() -> Vec4 {
        precondition(count >= 4, "toCVec3 needs at least 4 elements, got \(count).")
        return Vec4(self[0], self[1], self[2], self[3])
    }
    func toCVec4<S>(_ space: S.Type = S.self) -> CVec4<S> {
        precondition(count >= 4, "toCVec3 needs at least 4 elements, got \(count).")
        return Vec4(self[0], self[1], self[2], self[3]).toCVec4()
    }
}
