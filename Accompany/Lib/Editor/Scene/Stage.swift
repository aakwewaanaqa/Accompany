//
//  Scene.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

@MainActor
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

@MainActor
extension Stage {
    func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        [
            StageNode(name: "x", shape: ShapeLine(a: [0, 0, 0], b: [100,   0,   0], .redLine())),
            StageNode(name: "y", shape: ShapeLine(a: [0, 0, 0], b: [  0, 100,   0], .greenLine())),
            StageNode(name: "z", shape: ShapeLine(a: [0, 0, 0], b: [  0,   0, 100], .blueLine())),
        ].forEach({ node in
            guard let shape = node.shape else { return }
            let mtcp = ModelToCanvasParam(mtrx: node.toViewMtrx,
                                          cam: renderingCamera, canvasSize: size)
            _ = shape.render(mtcp, RenderParam(style: shape.style, ctx: ctx))
        })
        
        for node in nodes {
            guard let shape = node.shape else { continue }
            let mtcp = ModelToCanvasParam(mtrx: node.toViewMtrx,
                                          cam: renderingCamera, canvasSize: size)
            _ = shape.render(mtcp, RenderParam(style: shape.style, ctx: ctx))
        }
    }
}

@MainActor
extension Stage {
    struct Window : View {
        var stage     : Stage { Repo.s.stage }
        var camTarget : CVec3<Space.World>? {
            guard
                let firstUUID = Router.s.layer3.selection.first,
                let node      = Repo.s.stage.first(id: firstUUID)
            else { return [0, 0, 0].toCVec3() }
            return node.worldPos
        }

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
            Canvas { ctx, size in
                stage.draw(ctx, size)
            }
//            .pointerStyle(.grabIdle)
            .id(Repo.s.dirtiness.state)
            .focusable()
            .onKeyPress("k", action: {
                Repo.s.mutate({ s in
                    s.renderingCamera.pos += s.renderingCamera.rot.left.c3()
                })
                return .handled
            })
            .onKeyPress(";", action: {
                Repo.s.mutate({ s in
                    s.renderingCamera.pos += s.renderingCamera.rot.right.c3()
                })
                return .handled
            })
            .onKeyPress("K", action: {
                guard let target = camTarget else { return .ignored }
                Repo.s.mutate({ s in
                    s.renderingCamera.orbit(target: target, delta: -1)
                })
                return .handled
            })
            .onKeyPress(":", action: {
                guard let target = camTarget else { return .ignored }
                Repo.s.mutate({ s in
                    s.renderingCamera.orbit(target: target, delta: +1)
                })
                return .handled
            })
            .onKeyPress("o", action: {
                Repo.s.mutate({ s in
                    s.renderingCamera.pos += [0, 1, 0].toCVec3()
                })
                return .handled
            })
            .onKeyPress("l", action: {
                Repo.s.mutate({ s in
                    s.renderingCamera.pos += [0, -1, 0].toCVec3()
                })
                return .handled
            })
        }
    }
}
