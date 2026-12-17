//
//  Router+CameraPreview.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// v：從場景裡第一台 camera 看出去（框外變暗、不畫 grid／axis）。
    /// 構圖是固定的：相機移動的鍵不作用；可以照常 a 加點、z 封閉、h 加柄、c 共線、e 等長。v 或 Esc 離開
    func cameraPreview() -> StateChain {
        StateChain { self.stateTag = Router.previewTag }
        .guarder { Repo.s.getStage().firstCamera != nil && self.focusTool.focusing == "stage.detail.canvas" }
        .onKeyToPopAfterEntry("v")
        .onKeyToPop(.escape)
        .onKeyCall("a") { self.addPoint(at: self.canvasTool.cursor) }
        .onKeyCall("z") { self.toggleClosed() }
        .onKeyCall("c") { self.alignHandles(.collinear) }
        .onKeyCall("e") { self.alignHandles(.equalLength) }
        .onKeyCall("h") { self.toggleHandles() }
    }

    static let previewTag = "camera.preview"
    var isPreviewing : Bool { stateTag == Router.previewTag }
}
