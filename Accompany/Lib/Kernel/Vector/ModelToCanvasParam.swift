//
//  ToCanvasData.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

struct ModelToCanvasParam {
    var mtrx       : CVec4x4<Space.Model, Space.View>
    var cam        : Camera
    var canvasSize : CGSize
}
