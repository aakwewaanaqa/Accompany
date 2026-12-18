//
//  Router+MoveSelection.swift
//  Accompany
//

import Foundation

extension Router {
    /// Anchor 面板的 X／Y／Z 欄位：選取點的中心移到 value（規則見 Stage.moveCenter）
    func moveSelection(axis: Int, to value: Double) {
        let ids = anchorTool.selectionIds          // 先在 mutate 外讀好
        repo.mutateIfChanged { $0.moveCenter(ids, axis: axis, to: value) }
    }
}
