//
//  SceneHierarchy.swift
//  Accompany
//

import SwiftUI

// Unity 的 Hierarchy 視窗：樹狀列出 Node，點選同步到 selection。⌘ / ⇧ 點擊多選是 List 內建的。
struct SceneHierarchy: View {
    @Binding var nodes: [Node]
    @Bindable private var editor = Editor.shared

    var body: some View {
        List(nodes, children: \.childNodes, selection: $editor.selection) { node in
            Label(node.name, systemImage: icon(node))
        }
        // Unity Hierarchy 左上角的「+」：先一律加在最上層，之後再做「加在選到的物件底下」。
        .safeAreaInset(edge: .bottom) {
            HStack {
                Menu {
                    Button("空物件") { add(Node(name: "空物件")) }
                    Divider()
                    Button("圓柱") { add(Node(name: "圓柱", shape: Cylinder())) }
                    Button("路徑") { add(Node(name: "路徑", shape: Path3Obj())) }
                } label: {
                    Image(systemName: "plus")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                Spacer()
            }
            .padding(8)
        }
    }

    // 新增完直接選起來，跟 Unity 一樣可以馬上在 Inspector 改。
    private func add(_ node: Node) {
        nodes.append(node)
        editor.selection = [node.id]
    }

    private func icon(_ node: Node) -> String {
        (node.shape as? any ShapeEditor)?.icon ?? "cube.transparent"
    }
}
