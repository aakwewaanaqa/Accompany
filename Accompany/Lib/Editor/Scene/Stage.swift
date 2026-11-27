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
}

extension Stage {
    func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        [
            StageNode(name: "x", shape: ShapeLine(a: [0, 0, 0], b: [100,   0,   0], .redLine())),
            StageNode(name: "y", shape: ShapeLine(a: [0, 0, 0], b: [  0, 100,   0], .greenLine())),
            StageNode(name: "z", shape: ShapeLine(a: [0, 0, 0], b: [  0,   0, 100], .blueLine())),
        ].forEach({ node in
            guard let shape = node.shape else { return }
            let mtcp = ModelToCanvasParam(mtrx: node.mtrx(stage: self),
                                          cam: renderingCamera, canvasSize: size)
            _ = shape.render(mtcp, RenderParam(style: shape.style, ctx: ctx))
        })
        
        for node in nodes {
            guard let shape = node.shape else { continue }
            let mtcp = ModelToCanvasParam(mtrx: node.mtrx(stage: self),
                                          cam: renderingCamera, canvasSize: size)
            _ = shape.render(mtcp, RenderParam(style: shape.style, ctx: ctx))
        }
    }
}

extension Stage {
    struct Window : View {
        var stage : Stage { Repo.s.stage }

        var body: some View {
            let _ = Repo.s.dirtiness   // 登記依賴：mutate 後整個 body 重跑
            NavigationSplitView { sidebar } detail: { viewport }
        }

        var sidebar: some View {
            VStack(alignment: .leading) {
                Button("add", systemImage: "plus") {
                    Repo.s.mutate {
                        var node   = StageNode(name: "haha")
                        node.shape = ShapeLine(a: [50, 50, 0], b: [-50, 0, 0])
                        $0.nodes.append(node)
                    }
                }
                Layer3Tool.Window(stage: stage)
            }
        }

        var viewport: some View {
            // Window 沒有 stored 屬性，SwiftUI 會判定 Canvas 沒變而跳過重畫；用 revision 當身分強制重建。
            Canvas { ctx, size in stage.draw(ctx, size) }
                .id(Repo.s.dirtiness.state)
                .focusable()
                .onKeyPress("a", action: {
                    Repo.s.mutate({ s in
                        s.renderingCamera.fly([-1, 0, 0].toCVec3(), 1)
                    })
                    return .handled
                })
                .onKeyPress("d", action: {
                    Repo.s.mutate({ s in
                        s.renderingCamera.fly([1, 0, 0].toCVec3(), 1)
                    })
                    return .handled
                })
        }
    }
}
