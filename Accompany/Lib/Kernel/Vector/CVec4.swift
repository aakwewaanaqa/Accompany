//
//  CVec4.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//


import simd

struct CVec4<S> {
    var raw    : Vec4
    var x      : Double { self.raw.x }
    var y      : Double { self.raw.y }
    var z      : Double { self.raw.z }
    var w      : Double { self.raw.w }
    var length : Double { raw.length }
    
    static func + (a: CVec4<S>, b: CVec4<S>) -> CVec4<S> {
        (a.raw + b.raw).cv4()
    }
    static func - (a: CVec4<S>, b: CVec4<S>) -> CVec4<S> {
        (a.raw - b.raw).cv4()
    }
    static func * (a: CVec4<S>, b: Double) -> CVec4<S> {
        (a.raw * b).cv4()
    }
    static func / (a: CVec4<S>, b: Double) -> CVec4<S> {
        (a.raw / b).cv4()
    }
    
    static func += (a: inout CVec4<S>, b: CVec4<S>) -> Void {
        a = (a.raw + b.raw).cv4()
    }
    static func -= (a: inout CVec4<S>, b: CVec4<S>) -> Void {
        a = (a.raw - b.raw).cv4()
    }
    static func *= (a: inout CVec4<S>, b: Double) -> Void {
        a = (a.raw * b).cv4()
    }
    static func /= (a: inout CVec4<S>, b: Double) -> Void {
        a = (a.raw / b).cv4()
    }
    
    static func • (a: CVec4<S>, b: CVec4<S>) -> Double {
        dot(a.raw, b.raw)
    }
}

extension [Double] {
    func cv4<S>(_ space: S.Type = S.self) -> CVec4<S> {
        precondition(count >= 4, "toCVec3 needs at least 4 elements, got \(count).")
        return Vec4(self[0], self[1], self[2], self[3]).cv4()
    }
}
