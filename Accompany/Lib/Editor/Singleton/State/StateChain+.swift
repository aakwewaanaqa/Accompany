//
//  StateChain+.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

extension StateChain {
    func guarder(_ predicate : @escaping () -> Bool) -> StateChain {
        let copied = body
        body = { p in
            if predicate() {
                return copied(p)
            }
            return .pop(false)
        }
        return self
    }
    
    func onKeyToPop(_ key : KeyEquivalent, _ mod : EventModifiers = EventModifiers(), eat : Bool = true, onPop : @escaping () -> Void = {}) -> StateChain {
        let copied = body
        body = { p in
            switch p {
            case .inputKey(key, mod):
                onPop()
                return .pop(eat)
            default: return copied(p)
            }
        }
        return self
    }
    
    func onKey(_ key : KeyEquivalent, _ mod : EventModifiers = EventModifiers(), @StateBuilder _ next : @escaping () -> [StateChain]) -> StateChain {
        let copied = body
        body = { p in
            switch p {
            case .inputKey(key, mod):
                guard let chain = StateChain.callChains(p, next())
                else { return copied(p) }
                return .chain(chain)
            default: return copied(p)
            }
        }
        return self
    }
    
    func onCursorMove(_ onMove : @escaping (CVec2<Space.Canvas>) -> Void) -> StateChain {
        let copied = body
        body = { p in
            switch p {
            case .cursorMove(let delta):
                onMove(delta)
                return .stay
            default: return copied(p)
            }
        }
        return self

    }

    func onCursorScroll(_ onScroll : @escaping (CVec2<Space.Canvas>, EventModifiers) -> Void) -> StateChain {
        let copied = body
        body = { p in
            switch p {
            case .cursorScroll(let delta, let mod):
                onScroll(delta, mod)
                return .stay
            default: return copied(p)
            }
        }
        return self

    }
    
    func onPredict(_ predicate : @escaping () -> Bool,  @StateBuilder next : @escaping () -> [StateChain]) -> StateChain {
        let copied = body
        body = { p in
            guard
                predicate(),
                let chain = StateChain.callChains(p, next())
            else { return copied(p) }
            return .chain(chain)
        }
        return self
    }
            
    private static func callChains(_ p : StatePulseType, _ chains : [StateChain]) -> StateChain? {
        for chain in chains {
            let r = chain.body(p)
            switch r {
            case .pop          : continue
            case .stay         : return chain
            case .chain(let c) : return c
            }
        }
        return nil
    }
}
