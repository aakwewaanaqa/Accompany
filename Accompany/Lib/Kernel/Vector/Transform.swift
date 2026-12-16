//
//  Transform.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//


import Foundation
import simd

struct Transform : Hashable {
    var pos = Vec3.zero
    var rot = Quat.identity

    // local = T · R：先轉再搬。
    var toParentMtrx: Vec4x4 {
        Vec4x4.translationMtrx(pos) * rot.matrix
    }
}

/// simd_quatd 不是 Codable：rot 存成 [ix, iy, iz, r]（quat.vector）
extension Transform : Codable {
    enum CodingKeys : String, CodingKey { case pos, rot }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(pos, forKey: .pos)
        try c.encode(rot.vector, forKey: .rot)
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pos = try c.decode(Vec3.self, forKey: .pos)
        rot = Quat(vector: try c.decode(SIMD4<Double>.self, forKey: .rot))
    }
}
