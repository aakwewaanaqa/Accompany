//
//  NodeInspector.swift
//  Accompany
//

import SwiftUI

// 選到 Node 時的 Inspector：名稱、Transform，再加上形狀自己的區塊。
struct NodeInspector: View {
    @Binding var node: Node

    var body: some View {
        Section("物件") {
            TextField("名稱", text: $node.name)
        }
        Section("Transform") {
            EditorGUI.vector3("位置", $node.transform.position)
        }
        // 有掛 ShapeEditor 的形狀才有參數可調。
        if let shape = node.shape as? any ShapeEditor {
            AnyView(shape.section(in: $node))
        }
    }
}
