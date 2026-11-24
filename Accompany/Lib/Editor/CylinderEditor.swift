//
//  CylinderEditor.swift
//  Accompany
//

import SwiftUI

extension Cylinder: ShapeEditor {
    var icon : String { "cylinder" }
    var title: String { "圓柱" }

    static func fields(_ shape: Binding<Cylinder>) -> some View {
        EditorGUI.slider("半徑", shape.radius, 1...100)
        EditorGUI.slider("高度", shape.height, 1...200)
        ColorPicker("填色", selection: shape.color)
        ColorPicker("外框", selection: shape.stroke)
        EditorGUI.slider("外框粗細", shape.strokeWidth, 0...10)
    }
}
