//
//  Siseon.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/7.
//

/// 시선
struct Siseon {
    var world : CVec3<Space.World>
    var view  : CVec3<Space.View>
    var clip  : CVec3<Space.Clip>
    var proj  : CVec2<Space.Projection>?
    var canv  : CVec2<Space.Canvas>?
    
    var isInSight : Bool   { proj != nil }
    var depth     : Double { view.depth }   // 離相機多遠（沿視線）
}
