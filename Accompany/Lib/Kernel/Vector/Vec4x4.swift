//
//  Matrix44.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import simd

extension Array<Array<Double>> {
    func toCVec4x4<From, To>(_ from: From.Type = From.self, _ to: To.Type = To.self) -> CVec4x4<From, To> {
        Vec4x4(rows: [
            Vec4(self[0]),
            Vec4(self[1]),
            Vec4(self[2]),
            Vec4(self[3]),
        ]).toCVec4x4(from, to)
    }
}

typealias Vec4x4 = simd_double4x4
extension Vec4x4 {
    static func translationMtrx(_ t: Vec3) -> Vec4x4 {
        Vec4x4(rows: [
            [1, 0, 0, t.x],
            [0, 1, 0, t.y],
            [0, 0, 1, t.z],
            [0, 0, 0, 1  ],
        ])
    }

    // 三個軸放進 row：乘上點等於對三個軸各做一次 dot（R⁻¹ = Rᵀ）。
    static func rotationMtrx(rows r: Vec3, _ u: Vec3, _ b: Vec3) -> Vec4x4 {
        Vec4x4(rows: [
            [r.x, r.y, r.z, 0],
            [u.x, u.y, u.z, 0],
            [b.x, b.y, b.z, 0],
            [0,   0,   0,   1],
        ])
    }
    
    func transformPoint(_ p: Vec3) -> Vec3 {
        (self * p.xyzw(1.0)).xyz
    }
    func transformDirection(_ p: Vec3) -> Vec3 {
        (self * p.xyzw(0.0)).xyz
    }

    func toCVec4x4<From, To>(_ from: From.Type = From.self, _ to: To.Type = To.self) -> CVec4x4<From, To> {
        CVec4x4<From, To>(raw: self)
    }
    
    static func <* (lhs: Vec4x4, rhs: Vec4x4) -> Vec4x4 {
        lhs * rhs
    }

    static func </ (lhs: Vec4x4, rhs: Vec4x4) -> Vec4x4 {
        lhs.inverse * rhs
    }
}

// 把 From 空間的點換到 To 空間。
// 乘法從右往左做：右邊的 To 要接上左邊的 From，<From, To> * <A, From> = <A, To>。
struct CVec4x4<From, To> {
    var raw : Vec4x4 = matrix_identity_double4x4

    static func <* <A>(a: CVec4x4<From, To>, b: CVec4x4<A, From>) -> CVec4x4<A, To> {
        CVec4x4<A, To>(raw: a.raw <* b.raw)
    }

    static func </ <A>(a: CVec4x4<From, To>, b: CVec4x4<A, To>) -> CVec4x4<A, From> {
        a.inverse <* b
    }
    
    func transformPoint(_ p: CVec3<From>) -> CVec3<To> {
        raw.transformPoint(p.raw).c3(To.self)
    }
    func transformDirection(_ v: CVec3<From>) -> CVec3<To> {
        raw.transformDirection(v.raw).c3(To.self)
    }
    
    // 反矩陣：方向也跟著反過來，<Model, World> 的反是 <World, Model>。
    var inverse: CVec4x4<To, From> {
        CVec4x4<To, From>(raw: raw.inverse)
    }
}
