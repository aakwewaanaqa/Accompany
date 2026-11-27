//
//  Layer3Tool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

/// A 3D Layer window for drawing its like a `Hierarchy` in Unity
@Observable
final class Layer3Tool : Tool, NodeSelection.Receiver {
    var stage     : Stage     { Repo.s.stage }
    var selection : Set<UUID> = Set()
        
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        return false
    }
    
    func on(_ s: NodeSelection) {
        selection = s.selection
    }
    
    struct Window : View {
        let stage            : Stage
        @State var selection : Set<UUID> = Set()

        var body: some View {
            DisclosureGroup {
                ForEach(stage.getRoots()) { root in
                    NodeRow(node: root, stage: stage)
                }
            } label: { Text("Layer") }
        }
    }

    /// One node; recurses into its children with a DisclosureGroup.
    struct NodeRow : View {
        var tool  : Layer3Tool { Router.s.layer3 }
        let node  : StageNode
        let stage : Stage

        @ViewBuilder
        var lebel : some View {
            let isMe  = tool.selection.contains(node.id)
            let label = Button {
                Router.s.broadcast(NodeSelection(selection: [node.id]))
            } label: {
                Text(node.name)
            }
                .buttonStyle(.borderedProminent)
                .tint(isMe ? .accentColor : .white)
                .padding(.bottom, 1)
            label
        }
        
        var body : some View {
            let kids = node.getChildren(stage: stage)
            if kids.isEmpty {
                self.lebel
            } else {
                DisclosureGroup {
                    ForEach(kids) { NodeRow(node: $0, stage: stage)
                    }
                } label: { self.lebel }
            }
        }
    }
}
