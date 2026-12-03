//
//  StateTree.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

struct StateTree {
    var stack : Stack<StateChain> = Stack()
    var root  : StateChain
    
    init() { root = StateChain {} }
    init(_ root : StateChain) { self.root = root }
    init(@StateBuilder _ root : () -> [StateChain]) { self.root = .seq(root) }
    
    mutating func run(_ p : StatePulseType) -> Void {
        guard let peak = stack.peak
        else {
            switch root.body(p) {
            case .stay, .pop, .bubble : return
            case .next(let deeper)    : stack.push(deeper)
            }
            return
        }
        
        switch peak.body(p) {
        case .stay : return
        case .pop    : let _ = stack.pop()
        case .bubble : let _ = stack.pop(); run(p)
        case .next(let deeper): stack.push(deeper)
        }
    }
}
