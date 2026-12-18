//
//  Router+SelectAll.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// ⌘A：選了 shape → 選它們的所有錨點（不含柄）；什麼都沒選 → 選 Layer 上所有 shape
    func selectAll() {
        let stage = repo.getStage()
        if layerTool.selectionIds.isEmpty {
            layerTool.selectionIds = stage.layerShapeIds
            anchorTool.selectionIds = []
        } else {
            anchorTool.selectionIds = stage.anchorIds(ofShapes: layerTool.selectionIds)
        }
        stateTree.run(.pulse)          // 有選點了 → 進選點模式
        repo.drawCall {}               // 只是選取變了：重畫就好
    }
}

extension Stage {
    /// Layer 上看得到的 shape（editorHidden 的格線、三軸不算）
    var layerShapeIds : Set<UUID> {
        Set(objects.compactMap { $0 as? any StageShape }.filter { !$0.editorHidden }.map(\.id))
    }

    /// 這些 path 的所有錨點（AnchorObject id，不含柄）
    func anchorIds(ofShapes ids: Set<UUID>) -> Set<UUID> {
        let cas = Dictionary(objects.compactMap { $0 as? CurveAnchorObject }.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        return objects.reduce(into: Set<UUID>()) { result, obj in
            guard let path = obj as? ShapePath, ids.contains(path.id) else { return }
            result.formUnion(path.points.compactMap { cas[$0.id]?.current.id })
        }
    }
}
