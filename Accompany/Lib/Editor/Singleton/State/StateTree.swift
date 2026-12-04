//
//  StateTree.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

@MainActor
struct StateTree {
    var stack : Stack<StateChain> = Stack()
    var root  : StateChain
    
    init() { root = StateChain {} }
    init(_ root : StateChain) { self.root = root }
    init(@StateBuilder _ root : @escaping () -> [StateChain]) {
        self.root = StateChain { p in
            for chain in root() {
                switch chain.body(p) {
                case .pop          : continue
                case .stay         : return .chain(chain)
                case .chain(let c) : return .chain(c)
                }
            }
            return .stay
        }
    }
    
    mutating func run(_ p : StatePulseType) -> Void {
        guard let peak = stack.peak
        else {
            switch root.body(p) {
            case .stay, .pop   : return
            case .chain(let c) : stack.push(c)
            }
            return
        }
        
        switch peak.body(p) {
        case .stay         : return
        case .pop(let eat) :
            stack.pop()
            if eat { run(.pulse) }
            else   { run(p) }
        case .chain(let c) : stack.push(c)
        }
    }
}
