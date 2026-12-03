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
    var rootNodes : [IdH<StageNode>] {
        objects
            .compactMap({ $0 as? StageNode })
            .filter({ $0.isRoot })
            .compactMap({ $0.idh })
    }
}

@MainActor
extension Stage {
    struct Window : View {
        @FocusState var focusingWindow : String?
        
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
                            node: node.idh,
                            anchorA: achorA.idh,
                            anchorB: achorB.idh,
                        )
                        node.shape = IdH(id: shape.id)
                        s.objects.append(contentsOf: [
                            node,
                            achorA,
                            achorB,
                            shape
                        ] as [any StageObject])
                    }
                }
                .focused($focusingWindow, equals: "stage.navigation.button.add")
                LayerTool.Window(stage: stage)
            }
        }

        var viewport: some View {
            Canvas { ctx, size in
                let _ = Repo.s.dirtiness.state   // 在繪製 closure 裡登記依賴
                let _ = Router.s.shapeTool.renderShapes(ctx, size)
                let _ = Router.s.anchorTool.renderAnchors(ctx, size)
            }
            .onChange(of: self.focusingWindow, initial: true) { oldValue, newValue in
                Router.s.focusTool.focusing = newValue
            }
            .focused($focusingWindow, equals: "stage.detail.canvas")
            .focusable()
            .gesture(
                SpatialTapGesture().onEnded { event in
                    let p = event.location.toCVec2(Space.Canvas.self)
                    Router.s.anchorTool.tap(p)
                    Router.s.stateTree.run(.pulse)
                }
            )
            .onModifierKeysChanged() { old, new in
                dump(EventModifiers.shift.intersection(new))
            }
            .onKeyPress(keys: ["g", .escape], action: { press in
                Router.s.stateTree.run(.inputKey(press.key, press.modifiers))
                return .handled
            })
            .onKeyPress(KeyEquivalent("k"), action: {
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
