//
//  Material.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

protocol Material {
    
}

struct ApearanceMaterial : Material {
    var styles : [Style]
}

struct StyleMaterial : Material {
    var style : Style
}
