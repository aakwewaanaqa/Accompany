//
//  Dirtiness.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/27.
//


import Observation

struct Dirtiness {
    var state : Int = 0
    
    mutating func setDirty () -> Void {
        state += 1
    }
}