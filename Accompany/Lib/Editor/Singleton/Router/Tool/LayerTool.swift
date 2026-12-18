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
    /// 選取真的變了 → selectionRevision 加一（Router.camTarget 用它判斷「重新選取過」）
    var selectionIds : Set<UUID> = [] { didSet { if oldValue != selectionIds { selectionRevision &+= 1 } } }
    private(set) var selectionRevision = 0
    var stage        : Stage     { Repo.s.getStage() }

    var selectedShapes : [any StageShape] {
        stage.objects
            .compactMap { $0 as? any StageShape }
            .filter { selectionIds.contains($0.id) }
    }

    /// shape 清單。用 macOS 原生 List selection：⌘ 點擊加減、Shift 範圍選、方向鍵移動
    struct Window : View {
        let stage : Stage
        var focus : FocusState<String?>.Binding     // 跟畫布共用文件視窗的 focus（⌘1 跳過來、Esc 跳回畫布）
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
                    ws.repo.drawCall {}   // 只是選取變了：重畫就好（不算修改、不進 undo）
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
            .focused(focus, equals: FocusTool.layer)
            .onExitCommand { ws.router.focusTool.request = FocusTool.canvas }   // Esc：跳回畫布（JetBrains 式）
        }
    }
}
