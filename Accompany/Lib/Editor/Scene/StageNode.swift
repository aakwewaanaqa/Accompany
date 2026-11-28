//
//  Node.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

@MainActor
struct StageNode : Identifiable {
    let id: UUID = UUID()
    
    private var transform : Transform           = Transform()
    private var parent    : UUID?               = nil
    private var children  : [UUID]              = []
    var name              : String
    var shape             : any StageNodeShape? = nil
    
    var isRoot      : Bool { parent == nil }
    var isOffspring : Bool { !isRoot }
    var hasChildren : Bool { !children.isEmpty }
    
    private var stage : Stage {
        Repo.s.stage
    }
    var worldPos : CVec3<Space.World>? {
        return self.toWorldMtrx.transformPoint(transform.pos.c3())
    }
}

@MainActor
extension StageNode {
    func contains (id: UUID, recursive: Bool) -> Bool {
        guard hasChildren else { return false }
        if children.contains(id) { return true }
        guard recursive else { return false }
        
        guard children.first(where: { childId in
            let childNode = stage.first(id: childId)
            return childNode?.contains(id: id, recursive: recursive) == true
        }) != nil else { return false }
        
        return true
    }
    
    var getParent : StageNode? {
        guard let parent = parent else { return nil }
        return stage.first(id: parent)
    }
    
    func getChildren(stage: Stage, familyTree: Bool = false) -> [StageNode] {
        let direct = children.compactMap { stage.first(id: $0) }
        guard familyTree else { return direct }
        return direct.flatMap { [$0] + $0.getChildren(stage: stage, familyTree: familyTree) }
    }
        
    var toWorldMtrx : CVec4x4<Space.Model, Space.World> {
        let stage = Repo.s.stage
        var at = self
        var result = transform.toParentMtrx
        while let pid = at.parent, let parent = stage.first(id: pid) {
            at = parent
            result = at.transform.toParentMtrx <* result
        }
        return result.c4()
    }
    
    var toViewMtrx : CVec4x4<Space.Model, Space.View> {
        var at = self
        var result = transform.toParentMtrx
        while let pid = at.parent, let parent = stage.first(id: pid) {
            at = parent
            result = at.transform.toParentMtrx <* result
        }
        result = stage.renderingCamera.view <* result
        return result.c4()
    }
}
