//
//  Transform.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//


import Foundation
import simd

struct Transform {
    var position = Vec3.zero
    var rotation = Quat.identity

    // local = T · R：先轉再搬。
    var toParentMtrx: Vec4x4 {
        Vec4x4.translationMtrx(position) * rotation.matrix
    }
}
