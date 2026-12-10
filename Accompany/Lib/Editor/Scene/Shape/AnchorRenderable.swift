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
}
