//
//  CameraObject.swift
//  Accompany
//

import Foundation

/// 場景裡的相機：輸出 SVG 用的構圖（跟編輯視角 canvasTool.camera 分開，像 Unity 的 Scene view vs Camera）
/// 掛 StageShape → 會出現在 Layer；不掛 ShapeRenderable → 不會被輸出，也還不會畫出來
@MainActor
struct CameraObject  : StageObject, StageShape {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "camera"
    var trans        : Transform
    var focal        : Double = 1000
    var width        : Int    = 1920     // 畫框，px
    var height       : Int    = 1080

    /// 從編輯視角建一台（之後 Align Camera to View 也走這個欄位）
    init(name: String = "camera", from view: Camera) {
        self.name  = name
        self.trans = view.trans
        self.focal = view.focal
    }

    /// 給投影用：沿用 Kernel 的 Camera
    var camera : Camera {
        var c   = Camera()
        c.trans = trans
        c.focal = focal
        return c
    }
}
