//
//  Window.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/6.
//


import Foundation
import SwiftUI

@MainActor
extension Stage {
    @MainActor
    struct ViewSection : View {
        @Environment(\.self) var env
        @FocusState var focusingWindow : String?
        
        var stage     : Stage { Repo.s.getStage() }
        var camTarget : CVec3<Space.World>? {
            guard let targetNode = Router.s.layerTool.selected?.get()
                    else { return [0, 0, 0].cv3() }
            return targetNode.worldPos
        }
        
        var body: some View {
            let _ = Repo.s.dirtiness   // 登記依賴：mutate 後整個 body 重跑
            NavigationSplitView { sidebar } detail: {
                let _ = Router.s.stateTree
                let tag = Router.s.stateTag
                
                viewport
                Text(tag).padding(4).id(tag)
            }
        }
        
        var sidebar: some View {
            VStack(alignment: .leading) {
                HStack {
                    let _ = Router.s.stateTree
                    Image(systemName: "plus")
                }
                .padding(.init(top: 0, leading: 4, bottom: 4, trailing: 0))
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    Repo.s.mutate { stage in
                        stage.objects.append(contentsOf: Primitives.curve(false, [50, 50, 0], [-50, 0, 0]))
                    }
                    Repo.s.mutate { s in
                        var node   = StageNode()
                        let achorA = AnchorObject([ 50, 50, 0])
                        let achorB = AnchorObject([-50,  0, 0])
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
                Divider()
                LayerTool.Window(stage: stage).padding().frame(maxHeight: .infinity)
            }.padding()
        }
        
        var viewport: some View {
            Canvas { ctx, size in
                let _ = Repo.s.dirtiness.state   // 在繪製 closure 裡登記依賴
                // 先組好這一幀的 context 再畫，不然畫的時候拿到的是上一幀的 size
                let rc = RenderContext(
                    ctx    : ctx,
                    camera : Router.s.canvasTool.camera,
                    size   : CVec2(raw: [size.width, size.height]),
                    focus  : camTarget ?? [0, 0, 0].cv3()
                )
                Router.s.canvasTool.rc = rc
                let _ = Router.s.shapeTool.renderShapes(rc)
                let _ = Router.s.anchorTool.renderAnchors(rc)
            }
            .onChange(of: self.focusingWindow, initial: true) { oldValue, newValue in
                Router.s.focusTool.focusing = newValue
            }
            .focusable()
            .focused($focusingWindow, equals: "stage.detail.canvas")
            .gesture(
                SpatialTapGesture().onEnded { event in
                    let p   = event.location.toCVec2(Space.Canvas.self)
                    let mod = NSEvent.modifierFlags.toEventModifiers()
                    Router.s.anchorTool.tap(p, mod)
                    Router.s.stateTree.run(.pulse)
            })
            .onContinuousHover(perform: { phase in
                switch phase {
                case .active(let cg): Router.s.canvasTool.setCursor(cg.toCVec2(Space.Canvas.self))
                case .ended: Router.s.canvasTool.setCursor(nil)
                }
            })
            .onKeyPress(keys: Router.s.listenedKeys, action: { press in
                // shift / capsLock 已經反映在字元上（k→K、;→:），再比 modifier 會配不到
                Router.s.stateTree.run(.inputKey(press.key, press.modifiers.subtracting([.shift, .capsLock])))
                return .handled
            })
        }
    }
}
