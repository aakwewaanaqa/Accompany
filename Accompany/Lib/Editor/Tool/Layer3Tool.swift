//
//  Layer3Tool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

/// A 3D Layer window for drawing its like a `Hierarchy` in Unity
@Observable
final class Layer3Tool : Tool {
    var stage: Stage
    
    init(scene: Stage) {
        self.stage = scene
    }
    
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        return false
    }
    
    struct Window : View {
        let stage : Stage

        var body: some View {
            VStack(alignment: .leading) {
                ForEach(stage.getRoots()) { NodeRow(node: $0, stage: stage) }
            }
        }
    }

    /// One node; recurses into its children with a DisclosureGroup.
    struct NodeRow : View {
        let node  : StageNode
        let stage : Stage

        var body: some View {
            let kids = node.getChildren(stage: stage)
            let label = Label(node.name, systemImage: "cube")
            if kids.isEmpty {
                label
            } else {
                DisclosureGroup {
                    ForEach(kids) { NodeRow(node: $0, stage: stage) }
                } label: { label }
            }
        }
    }
}
