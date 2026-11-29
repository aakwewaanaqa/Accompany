//
//  SceneShape.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

@MainActor
protocol StageShape : StageObject, Rendering {
}

@MainActor
protocol Rendering {
    func render (_ type: RenderType, _ ctx: GraphicsContext, _ canvasSize: CGSize) -> Bool
}
