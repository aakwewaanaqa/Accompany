//
//  ShapeRenderable.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/1.
//


import SwiftUI

@MainActor
protocol ShapeRenderable {
    func renderShape (_ ctx: GraphicsContext, _ canvasSize: CGSize) -> [Path]
}
