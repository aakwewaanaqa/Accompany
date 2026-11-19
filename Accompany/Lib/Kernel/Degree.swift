//
//  Degree.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import Foundation

struct Degree {
    var degree: Double
    var radian: Double {
        get { degree / 180 * .pi }
        set { degree = newValue / .pi * 180 }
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

extension Degree: ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
    init(floatLiteral value: Double) { self.degree = value }
    init(integerLiteral value: Int)  { self.degree = Double(value) }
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
