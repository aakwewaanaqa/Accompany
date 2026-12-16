//
//  CVec3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

import Foundation
import simd

struct CVec3<S> : Hashable, Codable {
    var raw    : Vec3
    var x      : Double   { self.raw.x }
    var y      : Double   { self.raw.y }
    var z      : Double   { self.raw.z }
    var xz     : CVec2<S> { [x, z].cv2() }
    var xy     : CVec2<S> { [x, y].cv2() }
    var length : Double { raw.length }
    var normalize : CVec3<S> {
        simd.normalize(raw).cv3()
    }
    
    func set(x : Double) -> CVec3 {
        CVec3(raw: [x, y, z])
    }
    func set(y : Double) -> CVec3 {
        CVec3(raw: [x, y, z])
    }
    func set(z : Double) -> CVec3 {
        CVec3(raw: [x, y, z])
    }
    
    static func + (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw + b.raw).cv3()
    }
    static func - (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw - b.raw).cv3()
    }
    static func * (a: CVec3<S>, b: Double) -> CVec3<S> {
        (a.raw * b).cv3()
    }
    static func / (a: CVec3<S>, b: Double) -> CVec3<S> {
        (a.raw / b).cv3()
    }
    
    static func += (a: inout CVec3<S>, b: CVec3<S>) -> Void {
        a = (a.raw + b.raw).cv3()
    }
    static func -= (a: inout CVec3<S>, b: CVec3<S>) -> Void {
        a = (a.raw - b.raw).cv3()
    }
    static func *= (a: inout CVec3<S>, b: Double) -> Void {
        a = (a.raw * b).cv3()
    }
    static func /= (a: inout CVec3<S>, b: Double) -> Void {
        a = (a.raw / b).cv3()
    }
    
    static func • (a: CVec3<S>, b: CVec3<S>) -> Double {
        dot(a.raw, b.raw)
    }
    static func × (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        cross(a.raw, b.raw).cv3()
    }
    
    func lerp (_ b : CVec3, _ t : Double) -> CVec3 {
        return self * (1 - t) + b * t
    }
    
    static var zero : CVec3 { CVec3(raw: [0, 0, 0]) }    
}

extension CVec3 where S == Space.NED {
    // ① yaw 為正往右轉、pitch 為正抬頭
    static func forward(yaw: Degree, pitch: Degree) -> CVec3<Space.NED> {
        [pitch.fCos() * yaw.fCos(), pitch.fCos() * yaw.fSin(), -pitch.fSin()].cv3(Space.NED.self)
    }

    // ② 只做軸的對應：x = E, y = −D, z = −N
    var toGL: CVec3<Space.World> {
        let (n, e, d) = (raw.x, raw.y, raw.z)
        return [e, -d, -n].cv3(Space.World.self)
    }
}

extension CVec3 : ExpressibleByArrayLiteral where S == Space.World {
    init(arrayLiteral elements: Double...) {
        raw = [elements[0], elements[1], elements[2]]
    }
    
    typealias ArrayLiteralElement = Double
}

extension CVec3 where S == Space.Model {
}

extension CVec3 where S == Space.View {
    var depth : Double { -self.z }
}

extension CVec3 where S == Space.Clip {
    var w : Double { self.z }
}

extension [CVec3<Space.World>] {
    var center : CVec3<Space.World> {
        self.reduce([0, 0, 0], { acc, next in acc + next }) / Double(self.count)
    }
}

extension [Double] {
    func cv3<S>(_ space: S.Type = S.self) -> CVec3<S> {
        precondition(count >= 3, "toCVec3 needs at least 3 elements, got \(count).")
        return Vec3(self[0], self[1], self[2]).cv3()
    }
}
