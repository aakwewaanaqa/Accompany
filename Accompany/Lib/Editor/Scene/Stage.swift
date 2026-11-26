//
//  Scene.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

struct Stage {
    var nodes           : [StageNode] = []
    var renderingCamera : Camera      = Camera()
    
    func getRoots () -> [StageNode] {
        nodes.filter({ $0.isRoot })
    }
    
    func first (id: UUID) -> StageNode? {
        nodes.first(where: { $0.id == id })
    }
    
    struct Window : View {
        var stage : Stage { Repo.s.stage }
        
        var body: some View {
            NavigationSplitView {
                VStack(alignment: .leading) {
                    HStack {
                        Button {
                            
                        } label: {
                            Label("add", systemImage: "plus")
                        }
                    }
                    Layer3Tool.Window(stage: stage)
                }
            } detail: {
                Canvas { ctx, size in
                    stage.nodes.forEach({ node in
                        guard let shape = node.shape else { return }
                        let _ = shape.render(
                            ModelToCanvasParam(
                                mtrx: node.mtrx(stage: stage),
                                cam: stage.renderingCamera,
                                canvasSize: size),
                            RenderParam(
                                style: shape.style,
                                ctx: ctx)
                        )
                    })
                }
            }
        }
    }
}
