//
//  CurveAnchorObject.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/8.
//

import Foundation

@MainActor
struct CurveAnchorObject : StageObject {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var current      : IdH<AnchorObject>
    var back         : IdH<AnchorObject>?
    var forth        : IdH<AnchorObject>?
}
