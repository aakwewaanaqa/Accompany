//
//  CVec2.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

import Foundation
import simd

struct CVec2<S> {
    var raw    : Vec2
    var x      : Double  { self.raw.x }
    var y      : Double  { self.raw.y }
    var length : Double  { raw.length }
    var cg     : CGPoint { CGPoint(x: x, y: y) }
    
    static func + (a: CVec2<S>, b: CVec2<S>) -> CVec2<S> {
        (a.raw + b.raw).c2()
    }
    static func - (a: CVec2<S>, b: CVec2<S>) -> CVec2<S> {
        (a.raw - b.raw).c2()
    }
    static func * (a: CVec2<S>, b: Double) -> CVec2<S> {
        (a.raw * b).c2()
    }
    static func / (a: CVec2<S>, b: Double) -> CVec2<S> {
        (a.raw / b).c2()
    }

    static func += (a: inout CVec2<S>, b: CVec2<S>) -> Void {
        a = (a.raw + b.raw).c2()
    }
    static func -= (a: inout CVec2<S>, b: CVec2<S>) -> Void {
        a = (a.raw - b.raw).c2()
    }
    static func *= (a: inout CVec2<S>, b: Double) -> Void {
        a = (a.raw * b).c2()
    }
    static func /= (a: inout CVec2<S>, b: Double) -> Void {
        a = (a.raw / b).c2()
    }
    
    static func • (a: CVec2<S>, b: CVec2<S>) -> Double {
        dot(a.raw, b.raw)
    }
    static func × (a: CVec2<S>, b: CVec2<S>) -> CVec3<S> {
        cross(a.raw.xyz(0), b.raw.xyz(0)).cv3()
    }
    
    func dist (_ b: CVec2) -> Double {
        (self - b).length
    }
    
    func lerp (_ b : CVec2, _ t : Double) -> CVec2 {
        self * (1 - t) + b * t
    }
    
    static var zero : CVec2 { CVec2(raw: [0, 0]) }
}

// Projection 是畫面中心為原點、Canvas 是左上角為原點：跟 camera 打交道用前者，畫圖、滑鼠用後者。
extension CVec2 where S == Space.Projection {
    func toCanvas(_ size: CVec2<Space.Canvas>) -> CVec2<Space.Canvas> {
        Vec2(x: self.x + size.x / 2, y: self.y + size.y / 2).c2()
    }
}

extension CVec2 where S == Space.Canvas {
    func toCG() -> CGPoint {
        CGPoint(x: self.x, y: self.y)
    }
}

extension CGPoint {
    func toCVec2<T>(_ t: T.Type) -> CVec2<T> {
        CVec2(raw: Vec2(x: x, y: y))
    }
    
    @MainActor
    func toProjection() -> CVec2<Space.Projection> {
        let size = Router.s.canvasTool.size
        return [x - size.x / 2, y - size.y / 2].cv2()
    }
}

extension [Double] {
    func cv2<S>(_ t : S.Type = S.self) -> CVec2<S> {
        CVec2(raw: [self[0], self[1]])
    }
}
