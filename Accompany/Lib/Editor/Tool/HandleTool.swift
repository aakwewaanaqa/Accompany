//
//  HandleTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/28.
//

import SwiftUI

final class HandleTool : Tool {
    var handles : [Handle] {
        guard
            let target    = Router.s.layer3.firstSelection,
            let node      = Repo.s.stage.first(id: target),
            case let mtrx = node.toWorldMtrx,
            let shape     = node.shape,
            let handles   = (shape as? ShapeLine)?.getHandles(mtrx)
                else { return [] }
        
            return handles
    }
    
    struct Overlay : View {
        var body : some View {
            Canvas { ctx, size in
                
            }
        }
    }
}
