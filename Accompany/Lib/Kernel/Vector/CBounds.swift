//
//  CBounds.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/8.
//


import Foundation
import simd

struct CBounds<S> : Codable {
    var center : CVec3<S>
    var size   : CVec3<S>
}

extension CBounds where S == Space.World {
    static var hundred : CBounds { CBounds(center: [0, 0, 0], size: [200, 200, 200]) }
}

extension CBounds {
    func clamp(_ v : CVec3<S>) -> CVec3<S> {
        let x = min(max(center.x - (size * 0.5).x, v.x), center.x + (size * 0.5).x)
        let y = min(max(center.y - (size * 0.5).y, v.y), center.y + (size * 0.5).y)
        let z = min(max(center.z - (size * 0.5).z, v.z), center.z + (size * 0.5).z)
        return CVec3<S>(raw: [x, y, z])
    }
}
