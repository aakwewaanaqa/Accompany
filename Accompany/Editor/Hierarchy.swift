//
//  Hierarchy.swift
//  Accompany
//

import SwiftUI

// Unity 的 Hierarchy 視窗：樹狀列出 Node，點選同步到 selection。
struct Hierarchy: View {
    let nodes: [Node]
    @Binding var selection: Node.ID?

    var body: some View {
        List(nodes, children: \.childNodes, selection: $selection) { node in
            Label(node.name, systemImage: icon(node))
        }
    }

    private func icon(_ node: Node) -> String {
        (node.shape as? any ShapeEditor)?.icon ?? "cube.transparent"
    }
}
