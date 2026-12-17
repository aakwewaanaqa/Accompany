//
//  CameraObject.swift
//  Accompany
//

import Foundation
import CoreGraphics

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

    /// 在 size 大小的畫布上預覽：畫框等比縮放到剛好放得下、置中。
    /// 回傳縮放後的 Camera（focal × scale）和畫框的位置；框內的投影 = SVG 輸出等比縮小
    func preview(in size: CVec2<Space.Canvas>) -> (camera: Camera, frame: CGRect) {
        let w = Double(width), h = Double(height)
        let scale = min(size.x / w, size.y / h)
        var c   = camera
        c.focal = focal * scale
        let frame = CGRect(x: (size.x - w * scale) / 2, y: (size.y - h * scale) / 2,
                           width: w * scale, height: h * scale)
        return (c, frame)
    }

    /// 給投影用：沿用 Kernel 的 Camera
    var camera : Camera {
        var c   = Camera()
        c.trans = trans
        c.focal = focal
        return c
    }
}

extension Stage {
    /// 場景裡第一台 camera：SVG 輸出和預覽都用它
    var firstCamera : CameraObject? {
        objects.lazy.compactMap { $0 as? CameraObject }.first
    }
}
