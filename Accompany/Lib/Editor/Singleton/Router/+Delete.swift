//
//  Router+Delete.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// ⌫ 的唯一入口：選了點 → 刪點；沒選點 → 刪選取的 shape。
    /// 只掛在相機模式：選點模式遇到 ⌫ 會先彈出來，所以一個 ⌫ 只刪一次
    func deleteSelection() {
        if anchorTool.hasSelection { deleteSelectedPoints() } else { deleteSelectedShapes() }
    }

    /// ⌫（選了點）：刪選取的點。規則見 Stage.deletePoints
    func deleteSelectedPoints() {
        let ids = anchorTool.selectionIds          // 先在 mutate 外讀好
        guard !ids.isEmpty else { return }
        Repo.s.mutate { $0.deletePoints(ids) }
        anchorTool.selectionIds = []
        // path／line 整個被刪掉的話，Layer 選取也拿掉
        let alive = Set(Repo.s.getStage().objects.map(\.id))
        layerTool.selectionIds.formIntersection(alive)
    }

    /// ⌫（沒選點）：刪選取的 shape（含 camera）
    func deleteSelectedShapes() {
        let ids = layerTool.selectionIds
        guard !ids.isEmpty else { return }
        Repo.s.mutate { $0.deleteShapes(ids) }
        layerTool.selectionIds  = []
        anchorTool.selectionIds = []
    }
}

extension Router {
    /// ⌘Z／⇧⌘Z：換回快照後，選取裡已經不存在的東西拿掉
    func undo() { Repo.s.undo(); pruneSelection() }
    func redo() { Repo.s.redo(); pruneSelection() }

    private func pruneSelection() {
        let alive = Set(Repo.s.getStage().objects.map(\.id))
        layerTool.selectionIds.formIntersection(alive)
        anchorTool.selectionIds.formIntersection(alive)
    }
}
