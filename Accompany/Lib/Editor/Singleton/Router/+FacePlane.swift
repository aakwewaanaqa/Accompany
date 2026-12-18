//
//  Router+FacePlane.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// f：相機轉成正對選取點的共同平面（直接跳過去，距離不變）。
    /// 之後 g 自由拖曳、a 加點都在「垂直於視線」的平面上 → 都會留在這個平面裡。
    /// 選了點 → 用選取的點；沒選點 → 用選取 path 的所有點。數學在 Camera.facing。
    /// 平移累積的 orbit 偏移會清掉：目標回到選取中心
    func faceSelection() {
        let points = repo.getStage().facePoints(selection: anchorTool.selectionIds, paths: selectedPathIds)
        guard let trans = canvasTool.camera.facing(points) else { return }
        self.repo.drawCall {
            self.canvasTool.camera.trans = trans
            self.resetTarget()            // 正對選取了 → orbit 目標也回到選取上
        }
    }
}
