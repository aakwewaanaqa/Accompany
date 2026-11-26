//
//  Node.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Foundation
import SwiftUI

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
}

extension StageNode {
    func contains (stage: Stage, id: UUID, recursive: Bool) -> Bool {
        guard hasChildren else { return false }
        if children.contains(id) { return true }
        guard recursive else { return false }
        
        guard children.first(where: { childId in
            let childNode = stage.first(id: childId)
            return childNode?.contains(stage: stage, id: id, recursive: recursive) == true
        }) != nil else { return false }
        
        return true
    }
    
    func getParent(stage: Stage) -> StageNode? {
        guard let parent = parent else { return nil }
        return stage.first(id: parent)
    }
    
    func getChildren(stage: Stage, familyTree: Bool = false) -> [StageNode] {
        let direct = children.compactMap { stage.first(id: $0) }
        guard familyTree else { return direct }
        return direct.flatMap { [$0] + $0.getChildren(stage: stage, familyTree: familyTree) }
    }
        
    func mtrx (stage : Stage) -> CVec4x4<Space.Model, Space.View> {
        var at = self
        var result = transform.toParentMtrx
        while let pid = at.parent, let parent = stage.first(id: pid) {
            at = parent
            result = at.transform.toParentMtrx <* result
        }
        result = stage.renderingCamera.view <* result
        return result.toCVec4x4()
    }
}
