//
//  Matrix44.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import simd

extension Array<Array<Double>> {
    func toCVec4x4<S>(_ space: S.Type = S.self) -> CVec4x4<S> {
        Vec4x4(rows: [
            Vec4(self[0]),
            Vec4(self[1]),
            Vec4(self[2]),
            Vec4(self[3]),
        ]).toCVec4x4(space)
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

    func toCVec4x4<S>(_ space: S.Type = S.self) -> CVec4x4<S> {
        CVec4x4<S>(raw: self)
    }
}

struct CVec4x4<S> {
    var raw : Vec4x4 = Vec4x4()
    
    static func * (a: CVec4x4<S>, b: CVec4x4<S>) -> CVec4x4<S> {
        CVec4x4(raw: a.raw * b.raw)
    }
}
