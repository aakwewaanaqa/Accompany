//
//  Router+CameraPreview.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// v：從場景裡第一台 camera 看出去（框外變暗、不畫 grid／axis）。
    /// 構圖是固定的：相機移動的鍵不作用；繪圖鍵照常可用（f 除外，見 previewDrawingOps）。v 或 Esc 離開
    func cameraPreview() -> StateChain {
        StateChain { self.stateTag = Router.previewTag }
        .guarder { self.repo.getStage().firstCamera != nil && self.focusTool.focusing == "stage.detail.canvas" }
        .onKeyToPopAfterEntry("v")
        .onKeyToPop(.escape)
        .onKeyCall(self.previewDrawingOps)
    }

    static let previewTag = "camera.preview"
    var isPreviewing : Bool { stateTag == Router.previewTag }
}
