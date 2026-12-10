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

    struct Window : View {
        let stage : Stage

        var body: some View {
            let shapes = stage.objects
                .compactMap { $0 as? any StageShape }
                .filter { !$0.editorHidden }
            DisclosureGroup {
                ForEach(shapes, id: \.id) { ShapeRow(shape: $0) }
            } label: { Text("Layer") }
        }
    }

    struct ShapeRow : View {
        let shape : any StageShape
        var tool  : LayerTool { Router.s.layerTool }

        var body : some View {
            let isMe = tool.selectionIds.contains(shape.id)
            Button {
                Router.s.layerTool.selectionIds = [shape.id]
                Repo.s.mutate({ _ in })
            } label: {
                Text(shape.name)
            }
                .buttonStyle(.borderedProminent)
                .tint(isMe ? .accentColor : .white)
                .padding(.bottom, 1)
        }
    }
}
