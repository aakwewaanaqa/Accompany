//
//  SceneShape.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

@MainActor
protocol StageNodeShape : StageObject {
    var  style : CShapeStyle { get set }
    func render (_ ctx: GraphicsContext, _ canvasSize: CGSize) -> Bool
}
