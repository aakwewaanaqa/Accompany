//
//  PathCommand3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

// 畫用的 SVG 式指令。編輯用 Anchor，這個由 Contour.cmds 算出來。
enum PathCommand3 {
    case move (to: Vec3)
    case line (to: Vec3)
    case cubic(c1: Vec3, c2: Vec3, end: Vec3)
    case close
}
