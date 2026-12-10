//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    var renderedHandle : [RenderedHandle] = []
    var selectionIds : Set<UUID> = []
    var selectionSet : Set<RenderedHandle> {
        Set(renderedHandle.filter({ selectionIds.contains($0.id) }))
    }
    var selected : RenderedHandle? {
        get { selectionSet.first }
        set { selectionIds = newValue.map({ [$0.id] }) ?? [] }
    }
    var hasSelection : Bool { !selectionIds.isEmpty }
    var isSingleSelection : Bool { selectionIds.count == 1 }
    var isMultiSelection : Bool { selectionIds.count > 1  }

    func hasSelected (_ id: UUID) -> Bool {
        return selectionIds.contains(id)
    }
    
    func clearSelection() -> Void {
        selectionIds = []
        Repo.s.mutate({ _ in })
    }
    
    func renderAnchors (_ renderables : [AnchorRenderable], _ rc: RenderContext) -> Void {
        renderedHandle = renderables.compactMap({
            $0.renderAnchors(rc)
        }).flatMap({ $0 })
    }
    
    func tap (_ p : CVec2<Space.Canvas>, _ e : EventModifiers = EventModifiers()) -> Void {
        defer { Repo.s.mutate({ _ in }) }
        
        if (e.contains(.shift)) {
            if let newSelected =
                renderedHandle
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                .map({ $0.id }) { selectionIds.insert(newSelected) }
        } else {
            if isSingleSelection {
                selected =
                renderedHandle
                .first(where: { a in
                    a.id != selected?.id && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                return
            }
            
            if isMultiSelection {
                selected =
                renderedHandle
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                return
            }
            
            selected =
            renderedHandle
            .first(where: { a in a.pos.dist(p) <= Router.s.initArgs.selectSensitivity })
        }
    }
}

extension AnchorTool {
    /// 選取點的 World 位置：直接用 id 從 stage 讀，不經過上一幀的 renderedHandle
    var selectedWorlds : [CVec3<Space.World>] {
        selectionIds.compactMap { IdH<AnchorObject>(id: $0).get()?.pos }
    }

    /// 點的編輯視窗（獨立 macOS 視窗，⌘⌥A）：列出選取 shape 的所有點，在這裡也能選。
    /// 用 macOS 原生 List selection：⌘ 點擊加減、Shift 範圍選、方向鍵移動
    struct Window : View {
        var tool : AnchorTool { Router.s.anchorTool }

        var body : some View {
            let _ = Repo.s.dirtiness   // 別的視窗 mutate 也要跟著重畫
            let shapes = Router.s.layerTool.selectedShapes
                .compactMap { $0 as? any StageShape & AnchorRenderable }
            let selection = Binding<Set<UUID>>(
                get: { tool.selectionIds },
                set: { ids in
                    tool.selectionIds = ids
                    Repo.s.mutate({ _ in })   // 通知 viewport 重畫選取狀態
                }
            )

            VStack(alignment: .leading, spacing: 0) {
                List(selection: selection) {
                    ForEach(shapes, id: \.id) { shape in
                        Section(shape.name) {
                            ForEach(Array(shape.anchors.enumerated()), id: \.element.id) { i, a in
                                row(i, a.get()?.pos).tag(a.id)
                            }
                        }
                    }
                }
                Divider()
                summary.padding(8)
            }
            .frame(minWidth: 260, minHeight: 240)
        }

        func row(_ i: Int, _ p: CVec3<Space.World>?) -> some View {
            HStack {
                Text("\(i)").foregroundStyle(.secondary).frame(width: 20, alignment: .trailing)
                if let p {
                    Text(xyz(p)).monospacedDigit()
                }
            }
        }

        @ViewBuilder
        var summary : some View {
            let worlds = tool.selectedWorlds
            if worlds.isEmpty {
                Text("已選 0 個點").foregroundStyle(.secondary)
            } else {
                HStack {
                    Text("已選 \(worlds.count) 個點")
                    Spacer()
                    Text(worlds.count == 1 ? "Position" : "Median").foregroundStyle(.secondary)
                    Text(xyz(worlds.center)).monospacedDigit()
                }
            }
        }

        func xyz(_ p: CVec3<Space.World>) -> String {
            [p.x, p.y, p.z].map { String(format: "%7.2f", $0) }.joined(separator: " ")
        }
    }
}
