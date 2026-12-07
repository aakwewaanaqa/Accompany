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
    var objects         : [any StageObject] = Primitives.stagePrimitives
    var renderingCamera : Camera            = Camera()
    
    var nodes : [StageNode] {
        objects.compactMap({ $0 as? StageNode })
    }
    var rootNodes : [IdH<StageNode>] {
        objects
            .compactMap({ $0 as? StageNode })
            .filter({ $0.isRoot })
            .compactMap({ $0.idh })
    }
}
