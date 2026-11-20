//
//  SceneInspector.swift
//  Accompany
//

import SwiftUI

// 沒選東西時的 Inspector：整個場景的設定（像 Keynote 點空白處選到投影片）。
struct SceneInspector: View {
    @Binding var camera: Camera
    @Binding var leaf  : Leaf
    @Binding var style : LeafStyle

    var body: some View {
        Section("相機") {
            EditorGUI.angleSlider("Yaw", $camera.yaw.degree, 0...360)
            EditorGUI.angleSlider("Pitch", $camera.pitch.degree, -89...89)
            EditorGUI.slider("高度", $camera.pos.raw.y, 0...300)
        }
        Section("莖") {
            EditorGUI.slider("長度", $leaf.stemLength, 0...300)
            EditorGUI.slider("寬度", $leaf.stemWidth, 0...40)
        }
        Section("葉片") {
            EditorGUI.slider("長度", $leaf.leafLength, 1...600)
            EditorGUI.slider("寬度", $leaf.leafWidth, 1...400)
        }
        Section("樣式") {
            ColorPicker("填色", selection: $style.fill)
            ColorPicker("外框", selection: $style.stroke)
            EditorGUI.slider("外框粗細", $style.strokeWidth, 0...20)
            ColorPicker("背景", selection: $style.background)
        }
        Section {
            Button("重設") {
                leaf = Leaf()
                style = LeafStyle()
                camera = Camera()
            }
        }
    }
}
