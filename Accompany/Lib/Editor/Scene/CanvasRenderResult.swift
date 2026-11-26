//
//  CanvasRenderResult.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//


import SwiftUI

struct CanvasRenderResult {
    enum State {
        case nothingToRender
        case tooNear
        case ok
    }
    
    var state : State
    var path  : [Path]
    
    static let none : CanvasRenderResult =
        CanvasRenderResult(
            state: .nothingToRender,
            path: []
        )
}
