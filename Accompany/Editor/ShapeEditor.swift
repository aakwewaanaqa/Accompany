//
//  ShapeEditor.swift
//  Accompany
//

import SwiftUI

// Unity 的 [CustomEditor(typeof(...))]：每種形狀在 Editor 這邊自己說要怎麼畫 Inspector。
// 寫成 extension 掛上去，Lib/Object 裡的形狀本身完全不知道 UI 的存在。
@MainActor
protocol ShapeEditor: SceneObject {
    associatedtype Fields: View
    var icon: String { get }   // Hierarchy 上的圖示（SF Symbol）
    var title: String { get }  // Inspector 的區塊標題
    @ViewBuilder static func fields(_ shape: Binding<Self>) -> Fields

    // Unity 的 OnSceneGUI：對每個要拖的點呼叫 ctx.point，拿回來的值不一樣就寫回去（見 HandleContext）。
    // 沒有 handle 的形狀不用寫。
    mutating func sceneGUI(_ ctx: HandleContext)
}

extension ShapeEditor {
    mutating func sceneGUI(_ ctx: HandleContext) {}

    // node.shape 是 any SceneObject，這裡的 Self 已經是具體型別，才能做出 Binding<Self>。
    func section(in node: Binding<Node>) -> some View {
        let shape = Binding<Self>(
            get: { node.wrappedValue.shape as! Self },
            set: { node.wrappedValue.shape = $0 })
        return Section(title) { Self.fields(shape) }
    }
}
