//
//  SceneShape.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import SwiftUI

protocol StageNodeShape {
    var  style : CShapeStyle { get set }
    func render (_ mtcp: ModelToCanvasParam, _ rp: RenderParam) -> Bool
}
