//
//  AnchorRenderable.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/1.
//


import SwiftUI

@MainActor
protocol AnchorRenderable {
    func renderAnchors (_ rc: RenderContext) -> [RenderedHandle]
    /// 這個 shape 用到的所有點（從資料來，不看相機；背後的點也在）
    var anchors : [IdH<AnchorObject>] { get }
    /// 每個點是第幾個 path 點、什麼角色（Anchor 面板顯示用）；沒有 path 結構的 shape 回空
    var anchorRoles : [UUID: (index: Int, role: HandleRole)] { get }
}

extension AnchorRenderable {
    var anchorRoles : [UUID: (index: Int, role: HandleRole)] { [:] }
}
