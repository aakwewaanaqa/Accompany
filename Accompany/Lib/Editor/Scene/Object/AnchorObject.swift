//
//  ShapeAnchor.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import Foundation

struct AnchorObject : StageObject {
    var id           : UUID               = UUID()
    var editorHidden : Bool               = false
    var pos          : CVec3<Space.World> = CVec3(raw: Vec3())   // 直接存 World：唯一的真相
    
    init(_ pos: Vec3) {
        self.pos = pos.cv3()
    }
    init(_ hidden: Bool, _ pos: Vec3) {
        editorHidden = hidden
        self.pos = pos.cv3()
    }
}
