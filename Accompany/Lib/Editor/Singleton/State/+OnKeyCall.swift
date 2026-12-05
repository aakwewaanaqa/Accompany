//
//  StateChain+OnKeyCall.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/5.
//

import SwiftUI

extension StateChain {
    
    func onKeyCall(_ key : KeyEquivalent, _ mod : EventModifiers = EventModifiers(), _ onTrigger : @escaping () -> Void) -> StateChain {
        let copied = body
        body = { p in
            switch p {
            case .inputKey(key, mod) : onTrigger(); return copied(p)
            default                  : return copied(p)
            }
        }
        return self
    }
    
    func onKeyCall (_ op : OnKeyCallOp) -> StateChain {
        return self.onKeyCall(op.key, op.mod, op.onTrigger)
    }
    
    func onKeyCall (_ ops : [OnKeyCallOp]) -> StateChain {
        var result = self
        for op in ops {
            result = result.onKeyCall(op)
        }
        return result
    }
    
}
