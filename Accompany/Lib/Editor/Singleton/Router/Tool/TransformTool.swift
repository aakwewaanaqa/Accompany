//
//  TransformTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/7.
//

import SwiftUI

@MainActor
final class TransformTool {
    var getter : (() -> Vec3)?     = nil
    var setter : ((Vec3) -> Void)? = nil
    
    struct Window : View {
        var body : some View {
            Text("Transform")
                .padding()
        }
    }
}
