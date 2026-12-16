//
//  Scene.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

@MainActor
struct Stage {
    var objects : [any StageObject] = Primitives.stagePrimitives
    var prefs   : EditorPrefs       = EditorPrefs()
}

struct EditorPrefs : Codable {
    var worldBounds = CBounds(center: [0, 0, 0], size: [200, 200, 200])
}
