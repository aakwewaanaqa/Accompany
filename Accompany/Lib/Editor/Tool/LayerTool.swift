//
//  LayerTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

/// A 3D Layer window for drawing its like a `Hierarchy` in Unity
@Observable
final class LayerTool : Tool {
    var selectionSet   : Set<RidH<StageNode>> = []
    var stage          : Stage            { Repo.s.stage }
    var selected       : RidH<StageNode>? { selectionSet.first }
            
    struct Window : View {
        let stage            : Stage
        @State var selection : Set<UUID> = Set()

        var body: some View {
            let rootNodes = stage.rootNodes.filter({
                guard let node = $0.get() else { return false }
                return node.editorHidden == false
            })
            DisclosureGroup {
                ForEach(rootNodes) { root in
                    NodeRow(node: root)
                }
            } label: { Text("Layer") }
        }
    }

    /// One node; recurses into its children with a DisclosureGroup.
    struct NodeRow : View {
        let node  : RidH<StageNode>
        var tool  : LayerTool { Router.s.layer3 }
        var stage : Stage      { Repo.s.stage }

        @ViewBuilder
        var nameLabel : some View {
            if let name = node.get()?.name {
                let isMe = tool.selectionSet.contains(where: { $0.id == node.id })
                Button {
                    Router.s.layer3.selectionSet = [node.id.ridh(StageNode.self)]
                    Repo.s.mutate({ f in })
                } label: {
                    Text(name)
                }
                    .buttonStyle(.borderedProminent)
                    .tint(isMe ? .accentColor : .white)
                    .padding(.bottom, 1)
            }
        }
        
        var body : some View {
            if let node = node.get() {
                if node.editorHidden == false {
                    let children = node.getChildren
                    if children.isEmpty {
                        self.nameLabel
                    } else {
                        DisclosureGroup {
                            ForEach(children) { NodeRow(node: $0)
                            }
                        } label: { self.nameLabel }
                    }
                }
            }
        }
    }
}
