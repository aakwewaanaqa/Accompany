//
//  SceneInspector.swift
//  Accompany
//

import SwiftUI

// 沒選東西時的 Inspector：整個場景的設定（像 Keynote 點空白處選到投影片）。
struct SceneInspector: View {
    @Bindable var scene: CScene

    var body: some View {
        Section("相機") {
            EditorGUI.angleSlider("Yaw", $scene.camera.yaw.degree, 0...360)
            EditorGUI.angleSlider("Pitch", $scene.camera.pitch.degree, -89...89)
            EditorGUI.slider("高度", $scene.camera.pos.raw.y, 0...300)
        }
        Section("樣式") {
            ColorPicker("背景", selection: $scene.background)
        }
        Section {
            Button("重設") {
                scene.camera = Camera()
                scene.background = CScene.defaultBackground
            }
        }
    }
}
