//
//  Router+Delete.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// ⌫：選了點 → 刪點；沒選點 → 刪選取的 shape
    func deleteSelection() {
        if anchorTool.hasSelection { deleteSelectedPoints() } else { deleteSelectedShapes() }
    }

    /// ⌫（選了點）：刪選取的點。規則見 Stage.deletePoints
    func deleteSelectedPoints() {
        let ids = anchorTool.selectionIds          // 先在 mutate 外讀好
        guard !ids.isEmpty else { return }
        repo.mutate { $0.deletePoints(ids) }
        anchorTool.selectionIds = []
        // path／line 整個被刪掉的話，Layer 選取也拿掉
        let alive = Set(repo.getStage().objects.map(\.id))
        layerTool.selectionIds.formIntersection(alive)
    }

    /// ⌫（沒選點）：刪選取的 shape（含 camera），接著選下一個（規則見 Stage.nextSelection）
    func deleteSelectedShapes() {
        let ids = layerTool.selectionIds
        guard !ids.isEmpty else { return }
        let next = repo.getStage().nextSelection(afterDeleting: ids)   // 刪之前先算
        repo.mutate { $0.deleteShapes(ids) }
        layerTool.selectionIds  = Set([next].compactMap { $0 })
        anchorTool.selectionIds = []
    }
}

extension Router {
    /// ⌘Z／⇧⌘Z：換回快照後，選取裡已經不存在的東西拿掉。
    /// 拖曳中按 ⌘Z = 取消這次拖曳（跟 Esc 一樣），並馬上離開拖曳模式
    func undo() {
        if isDragging {
            cancelDrag()
            stateTree.run(.pulse)                 // 拖曳模式的條件不成立了 → 現在就彈回選點模式
            return
        }
        repo.undo(); pruneSelection()
    }
    func redo() { repo.redo(); pruneSelection() }

    private func pruneSelection() {
        let alive = Set(repo.getStage().objects.map(\.id))
        layerTool.selectionIds.formIntersection(alive)
        anchorTool.selectionIds.formIntersection(alive)
    }
}
