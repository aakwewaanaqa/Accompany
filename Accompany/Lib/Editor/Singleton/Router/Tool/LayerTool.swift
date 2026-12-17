//
//  LayerTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

/// A 3D Layer window for drawing its like a `Hierarchy` in Unity
/// 目前是 shape 的平面清單；之後 GroupObject 再長出樹
@Observable
final class LayerTool : Tool {
    var selectionIds : Set<UUID> = []
    var stage        : Stage     { Repo.s.getStage() }

    var selectedShapes : [any StageShape] {
        stage.objects
            .compactMap { $0 as? any StageShape }
            .filter { selectionIds.contains($0.id) }
    }

    /// shape 清單。用 macOS 原生 List selection：⌘ 點擊加減、Shift 範圍選、方向鍵移動
    struct Window : View {
        let stage : Stage
        @Environment(Workspace.self) var ws      // 在文件視窗裡：用自己的，不用 Router.s
        var tool  : LayerTool { ws.router.layerTool }

        var body: some View {
            let shapes = stage.objects
                .compactMap { $0 as? any StageShape }
                .filter { !$0.editorHidden }
            let selection = Binding<Set<UUID>>(
                get: { tool.selectionIds },
                set: { ids in
                    tool.selectionIds = ids
                    ws.router.anchorTool.selectionIds = []   // 換 shape：舊的點選取不帶過去
                    ws.repo.mutate({ _ in })   // 通知 viewport 和 Anchor 視窗重畫
                }
            )

            List(selection: selection) {
                Section("Layer") {
                    ForEach(shapes, id: \.id) { shape in
                        Text(shape.name).tag(shape.id)
                    }
                }
            }
            .onDeleteCommand { ws.run { ws.router.deleteSelectedShapes() } }   // ⌫：刪選取的 shape
        }
    }
}
