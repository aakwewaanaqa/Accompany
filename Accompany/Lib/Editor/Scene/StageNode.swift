//
//  Node.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

@MainActor
struct StageNode : Identifiable, StageObject {        
    let id                : UUID                      = UUID()
    private var transform : Transform                 = Transform()
    private var parent    : IdH<StageNode>?           = nil
    private var children  : [IdH<StageNode>]          = []
    var getChildren       : [IdH<StageNode>] { children }
    var editorHidden      : Bool                      = false
    var name              : String                    = "new node"
    var shape             : IdH<any StageShape>?      = nil
    
    var isRoot      : Bool { parent == nil }
    var isOffspring : Bool { !isRoot }
    var hasChildren : Bool { !children.isEmpty }
        
    var worldPos : CVec3<Space.World>? {
        return self.toWorldMtrx.transformPoint(transform.pos.c3())
    }
}

@MainActor
extension StageNode {
    private var stage : Stage {
        Repo.s.getStage()
    }

    var toWorldMtrx : CVec4x4<Space.Model, Space.World> {
        var at = self
        var result = transform.toParentMtrx
        while let parent = at.parent?.get() {
            at = parent
            result = at.transform.toParentMtrx <* result
        }
        return result.c4()
    }
    
    func toViewMtrx (_ cam : Camera) -> CVec4x4<Space.Model, Space.View> {
        var at = self
        var result = transform.toParentMtrx
        while let parent = at.parent?.get() {
            at = parent
            result = at.transform.toParentMtrx <* result
        }
        result = cam.view <* result
        return result.c4()
    }
}
