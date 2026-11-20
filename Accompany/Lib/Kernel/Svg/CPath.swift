//
//  Path.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

enum PathCommand {
    case move (to: Vec3)
    case line (to: Vec3)
    case cubic(c1: Vec3, c2: Vec3, end: Vec3)
    case close
}

struct CPath {
    var cmds : [PathCommand]
    var mat  : Material
}
