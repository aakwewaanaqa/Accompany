//
//  StateChain.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

class StateChain {
    var body : (StatePulseType) -> StateResult
    
    init(_ onEnter: @escaping () -> Void) {
        self.body = { (p : StatePulseType) in
            onEnter()
            return StateResult.stay
        }
    }

    init(_ body: @escaping (StatePulseType) -> StateResult) {
        self.body = body
    }
}