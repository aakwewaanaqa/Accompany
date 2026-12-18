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
        /// 這個視窗自己的 Workspace：這裡一律用 ws，不用 Repo.s／Router.s（那是 focus 中的文件）
        @Environment(Workspace.self) var ws
        @FocusState var focusingWindow : String?
        @State var lastPinch : CGFloat = 1          // 捏合手勢上一次的倍率：每次只拿變化量
        
        var stage     : Stage { ws.repo.getStage() }
        
        var body: some View {
            let _ = ws.repo.dirtiness   // 登記依賴：mutate 後整個 body 重跑
            NavigationSplitView { sidebar } detail: {
                let _ = ws.router.stateTree
                let tag = ws.router.stateTag
                
                viewport
                Text(tag).padding(4).id(tag)
            }
            .background(WindowReader { ws.window = $0 })   // ⌘1／⌘0 從面板按時，要先把這個視窗叫到前景
        }
        
        var sidebar: some View {
            VStack(alignment: .leading) {
                HStack {
                    // ＋ 選單：新物件放在焦點、正對相機（數學在 Router.addShape）
                    Menu {
                        ForEach(NewShape.allCases, id: \.self) { kind in
                            Button(kind.label) { ws.run { ws.router.addShape(kind) } }
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    Spacer().frame(width: 8)
                    Button { ws.run { ws.router.addShape(.camera) } } label: { Image(systemName: "camera") }
                        .buttonStyle(.borderless)
                }
                .padding(.init(top: 0, leading: 4, bottom: 4, trailing: 0))
                .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
                LayerTool.Window(stage: stage, focus: $focusingWindow).padding().frame(maxHeight: .infinity)
            }.padding()
        }
        
        /// 相機預覽的畫框：框外變暗、框線
        static func drawPreviewMask(_ ctx: GraphicsContext, _ size: CGSize, _ frame: CGRect) {
            var outside = Path(CGRect(origin: .zero, size: size))
            outside.addRect(frame)
            ctx.fill(outside, with: .color(.black.opacity(0.45)), style: FillStyle(eoFill: true))
            ctx.stroke(Path(frame), with: .color(.secondary), lineWidth: 1)
        }

        var viewport: some View {
            Canvas { ctx, size in
                let _ = ws.repo.dirtiness.state   // 在繪製 closure 裡登記依賴
                // shape 畫圖會走 IdH.get()／Router.s：包在 ws.run 裡才會讀到這個視窗的 Repo
                ws.run {
                    let r      = ws.router
                    let canvas = CVec2<Space.Canvas>(raw: [size.width, size.height])
                    // 相機預覽：改用場景裡 camera 的視角（縮放到畫框剛好放得下）
                    let preview = r.isPreviewing ? ws.repo.getStage().firstCamera?.preview(in: canvas) : nil
                    // 先組好這一幀的 context 再畫，不然畫的時候拿到的是上一幀的 size
                    let rc = RenderContext(
                        ctx    : ctx,
                        camera : preview?.camera ?? r.canvasTool.camera,
                        size   : canvas,
                        focus  : r.camTarget ?? [0, 0, 0].cv3()
                    )
                    r.canvasTool.rc = rc
                    r.shapeTool.renderShapes(rc, hideHelpers: preview != nil)
                    r.anchorTool.renderAnchors(r.layerTool.selectedShapes.compactMap { $0 as? AnchorRenderable }, rc)
                    if let frame = preview?.frame { Self.drawPreviewMask(ctx, size, frame) }
                }
            }
            // ⌘1／⌘0（或 Layer 裡按 Esc）送來的請求 → 改自己的 focus
            .onChange(of: ws.router.focusTool.request) { _, request in
                guard let request else { return }
                focusingWindow = request
                ws.router.focusTool.request = nil
            }
            .onChange(of: self.focusingWindow, initial: true) { oldValue, newValue in
                ws.router.focusTool.focusing = newValue
            }
            .focusable()
            .focused($focusingWindow, equals: FocusTool.canvas)
            .gesture(
                SpatialTapGesture().onEnded { event in
                    let p   = event.location.toCVec2(Space.Canvas.self)
                    let mod = NSEvent.modifierFlags.toEventModifiers()
                    ws.run {
                        ws.router.anchorTool.tap(p, mod)
                        ws.router.stateTree.run(.pulse)
                    }
            })
            // 觸控板捏合：張開往前、捏合往後
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        let factor = value.magnification / lastPinch
                        lastPinch  = value.magnification
                        ws.run { ws.router.cameraPinch(factor) }
                    }
                    .onEnded { _ in lastPinch = 1 }
            )
            .onContinuousHover(perform: { phase in
                switch phase {
                case .active(let cg): ws.run { ws.router.canvasTool.setCursor(cg.toCVec2(Space.Canvas.self)) }
                case .ended:          ws.run { ws.router.canvasTool.setCursor(nil) }
                }
            })
            .onKeyPress(keys: ws.router.listenedKeys) { press in ws.run { ws.router.forwardKey(press) } }
            // ⌫、⌘A 會先被 macOS 變成系統指令（Delete、Select All），onKeyPress 收不到 → 在這裡接
            .onDeleteCommand { ws.run { ws.router.deleteCommand() } }
            .onCommand(#selector(NSResponder.selectAll(_:))) { ws.run { ws.router.selectAll() } }
        }
    }
}
