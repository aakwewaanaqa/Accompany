//
//  CVec3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

import Foundation
import simd

struct CVec3<S> {
    var raw : Vec3
    var x   : Double { self.raw.x }
    var y   : Double { self.raw.y }
    var z   : Double { self.raw.z }
    
    static func + (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw + b.raw).c3()
    }
    static func += (a: inout CVec3<S>, b: CVec3<S>) -> Void {
        a = (a.raw + b.raw).c3()
    }
    static func - (a: CVec3<S>, b: CVec3<S>) -> CVec3<S> {
        (a.raw - b.raw).c3()
    }
    static func * (a: CVec3<S>, b: Double) -> CVec3<S> {
        (a.raw * b).c3()
    }
}
