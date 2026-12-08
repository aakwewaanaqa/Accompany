//
//  CVec3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

import Foundation
import simd

struct CVec3<S> : Hashable {
    var raw    : Vec3
    var x      : Double   { self.raw.x }
    var y      : Double   { self.raw.y }
    var z      : Double   { self.raw.z }
    var xz     : CVec2<S> { CVec2(raw: [x, z]) }
    var length : Double { raw.length }
    var normalize : CVec3<S> {
        simd.normalize(raw).c3()
    }
    
    func set(y : Double) -> CVec3 {
        CVec3(raw: [x, y, z])
    }
    
    static func + (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw + b.raw).c3()
    }
    static func - (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw - b.raw).c3()
    }
    static func * (a: CVec3<S>, b: Double) -> CVec3<S> {
        (a.raw * b).c3()
    }
    static func / (a: CVec3<S>, b: Double) -> CVec3<S> {
        (a.raw / b).c3()
    }
    
    static func += (a: inout CVec3<S>, b: CVec3<S>) -> Void {
        a = (a.raw + b.raw).c3()
    }
    static func -= (a: inout CVec3<S>, b: CVec3<S>) -> Void {
        a = (a.raw - b.raw).c3()
    }
    static func *= (a: inout CVec3<S>, b: Double) -> Void {
        a = (a.raw * b).c3()
    }
    static func /= (a: inout CVec3<S>, b: Double) -> Void {
        a = (a.raw / b).c3()
    }
    
    static func • (a: CVec3<S>, b: CVec3<S>) -> Double {
        dot(a.raw, b.raw)
    }
    static func × (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        cross(a.raw, b.raw).c3()
    }
    
    static var zero : CVec3 { CVec3(raw: [0, 0, 0]) }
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

extension CVec3 : ExpressibleByArrayLiteral where S == Space.World {
    init(arrayLiteral elements: Double...) {
        raw = [elements[0], elements[1], elements[2]]
    }
    
    typealias ArrayLiteralElement = Double
}

extension CVec3 where S == Space.Model {
    @MainActor
    func toCanvas(_ mtrx: CVec4x4<Space.Model, Space.View>, _ cam: Camera) -> CVec2<Space.Canvas>? {
        let a       = mtrx.transformPoint(self)
        
        guard let b = cam.toProjection(a)
        else { return nil }
        
        let size    = Router.s.canvasTool.size
        let c       = b.toCanvas(size)
        return c
    }
}


