//
//  StateChain+.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

extension StateChain {
    func guarder(_ predicate : @escaping () -> Bool) -> StateChain {
        StateChain { p in
            if predicate() {
                return self.body(p)
            }
            return .bubble
        }
    }
    
    func onKeyToPop(_ key : KeyEquivalent, _ mod : EventModifiers = EventModifiers(), onPop : @escaping () -> Void) -> StateChain {
        return StateChain { p in
            switch p {
            case .inputKey(key, mod):
                onPop()
                return .pop
            default: return self.body(p)
            }
        }
    }
    
    func onKey(_ key : KeyEquivalent, _ mod : EventModifiers = EventModifiers(), @StateBuilder _ next : () -> [StateChain]) -> StateChain {
        let next = StateChain.seq(next)
        return StateChain { p in
            switch p {
            case .inputKey(key, mod): return .next(next)
            default: return self.body(p)
            }
        }
    }
    
    func onPredict(_ predicate : @escaping () -> Bool, @StateBuilder next : () -> [StateChain]) -> StateChain {
        let next = StateChain.seq(next)
        return StateChain { p in
            if predicate() { return .next(next) }
            return self.body(p)
            }
    }
            
    static func seq(@StateBuilder _ chains : () -> [StateChain]) -> StateChain {
        seq(chains())
    }

    static func seq(_ chains : [StateChain]) -> StateChain {
        if chains.count == 1 { return chains[0] }
        return StateChain { e in
            for c in chains {
                let r = c.body(e)
                if case .bubble = r { continue }
                return r
            }
            return .bubble
        }
    }
}
