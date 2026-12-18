//
//  StateChain+OnKeyCall.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/5.
//

import SwiftUI

extension StateChain {
    
    /// 按到這個鍵：先讓內層檢查這個模式還成不成立（guarder），成立才執行、並吃掉這個鍵。
    /// 不成立（內層要 pop）→ 不執行，原樣往外傳，讓上一層處理。
    /// 吃掉的意思：就算 onTrigger 讓模式失效（例如清掉選取），這個鍵也不會再被送到上一層（不會處理兩次）；
    /// 模式要彈出會在下一次輸入時發生
    func onKeyCall(_ key : KeyEquivalent, _ mod : EventModifiers = EventModifiers(), _ onTrigger : @escaping () -> Void) -> StateChain {
        let copied = body
        body = { p in
            guard case .inputKey(key, mod) = p else { return copied(p) }
            let inner = copied(p)
            if case .pop = inner { return inner }
            onTrigger()
            return inner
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
