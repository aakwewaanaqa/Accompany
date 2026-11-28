//
//  Degree.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import Foundation
import simd

extension Degree: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    init(floatLiteral value: Double) { self.degree = value }
    init(integerLiteral value: Int)  { self.degree = Double(value) }
}

struct Degree {
    var degree: Double
    var radian: Double {
        get { degree / 180 * .pi }
        set { degree = newValue / .pi * 180 }
    }
    
    init(rad: Double) {
        self.degree = rad / Double.pi * 180
    }
    init(degree: Double) {
        self.degree = degree
    }
    
    func clamp(_ min: Degree, _ max: Degree) -> Degree {
        var r = self
        if r < min { r = min }
        if r > max { r = max }
        return r
    }
    
    func repeating(_ len: Degree) -> Degree {
        var r = self % len
        if r.degree < 0 { r += len }
        return r
    }
}


extension Degree {
    func fSin() -> Double {
        sin(self.radian)
    }
    func fCos() -> Double {
        cos(self.radian)
    }
    func fTan() -> Double {
        tan(self.radian)
    }
    static func atan2(a: Vec2, b: Vec2) -> Degree {
        let cross = simd.cross(a, b).length
        let dot   = simd.dot(a, b)
        return Degree(rad: Foundation.atan2(cross, dot))
    }
}

extension Degree {
    static func > (a: Degree, b: Degree) -> Bool {
        a.degree > b.degree
    }
    static func >= (a: Degree, b: Degree) -> Bool {
        a.degree >= b.degree
    }
    static func < (a: Degree, b: Degree) -> Bool {
        a.degree < b.degree
    }
    static func <= (a: Degree, b: Degree) -> Bool {
        a.degree <= b.degree
    }
    static func + (a: Degree, b: Degree) -> Degree {
        Degree(degree: a.degree + b.degree)
    }
    static func += (a: inout Degree, b: Degree) -> Void {
        a = Degree(degree: a.degree + b.degree)
    }
    static func - (a: Degree, b: Degree) -> Degree {
        Degree(degree: a.degree - b.degree)
    }
    static func * (a: Degree, b: Double) -> Degree {
        Degree(degree: a.degree * b)
    }
    static func / (a: Degree, b: Double) -> Degree {
        Degree(degree: a.degree / b)
    }
    static func % (a: Degree, b: Degree) -> Degree {
        Degree(degree: a.degree.truncatingRemainder(dividingBy: b.degree))
    }
}
