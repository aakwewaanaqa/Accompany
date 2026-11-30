//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

@MainActor
final class Router {
    static let s = Router()

    let layer3     = LayerTool()
    let anchorTool = AnchorTool()
    let shapeTool  = ShapeTool()
    private(set) lazy var tools: [Tool] = [layer3]

    private init() {}
}
