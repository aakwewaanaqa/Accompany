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
    var objects         : [any StageObject] = Primitives.axes
    var renderingCamera : Camera            = Camera()
    
    var nodes : [StageNode] {
        objects.compactMap({ $0 as? StageNode })
    }
    var rootNodes : [RidH<StageNode>] {
        objects
            .compactMap({ $0 as? StageNode })
            .filter({ $0.isRoot })
            .compactMap({ $0.ridh })
    }    
}

@MainActor
extension Stage {
    func draw(_ ctx: GraphicsContext, _ size: CGSize) {
        let shapes = nodes.compactMap({ $0.shape?.get() as? Rendering })
        shapes.forEach({ let _ = $0.render(RenderType.Shape, ctx, size) })
        let selectesShapes = Router.s.layer3.selectionSet.compactMap({ $0.get()?.shape?.get() as? Rendering })
        selectesShapes.forEach({ let _ = $0.render(RenderType.Anchor, ctx, size) })
    }
}

@MainActor
extension Stage {
    struct Window : View {
        var stage     : Stage { Repo.s.stage }
        var camTarget : CVec3<Space.World>? {
            guard let targetNode = Router.s.layer3.selected?.get()
            else { return [0, 0, 0].toCVec3() }
            return targetNode.worldPos
        }

        var body: some View {
            let _ = Repo.s.dirtiness   // 登記依賴：mutate 後整個 body 重跑
            NavigationSplitView { sidebar } detail: { viewport }
        }

        var sidebar: some View {
            VStack(alignment: .leading) {
                Button("add", systemImage: "plus") {
                    Repo.s.mutate { s in
                        var node   = StageNode()
                        let achorA = ShapeAnchor([50, 50, 0])
                        let achorB = ShapeAnchor([-50, 0, 0])
                        let shape  = ShapeLine(
                            node: node.ridh,
                            anchorA: achorA.ridh,
                            anchorB: achorB.ridh,
                        )
                        node.shape = RidH(id: shape.id)
                        s.objects.append(contentsOf: [
                            node,
                            achorA,
                            achorB,
                            shape
                        ] as [any StageObject])
                    }
                }
                LayerTool.Window(stage: stage)
            }
        }

        var viewport: some View {
            Canvas { ctx, size in
                let _ = Repo.s.dirtiness.state   // 在繪製 closure 裡登記依賴
                stage.draw(ctx, size)
            }
//            .id(Repo.s.dirtiness.state)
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
            .overlay {
                AnchorTool.Overlay()
            }
        }
    }
}
