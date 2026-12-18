//
//  Router+Handles.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// h：選取的 path 點加上／拿掉兩根柄（規則見 Stage.toggleHandles）
    func toggleHandles() {
        let ids   = anchorTool.selectionIds
        let paths = selectedPathIds
        guard !ids.isEmpty, !paths.isEmpty else { return }
        var removed : Set<UUID> = []
        // 沒有任何變化（例如沒有鄰點）就當沒發生：不標髒、不多一步 undo
        Repo.s.mutateIfChanged { s in
            let r = s.toggleHandles(points: ids, in: paths)
            removed = r.removed
            return r.changed
        }
        anchorTool.selectionIds.subtract(removed)
    }

    /// c／e：選取點的兩根柄拉成共線／等長（規則見 Stage.alignHandles）
    func alignHandles(_ align: HandleAlign) {
        let ids   = anchorTool.selectionIds
        let paths = selectedPathIds
        guard !ids.isEmpty, !paths.isEmpty else { return }
        Repo.s.mutateIfChanged { $0.alignHandles(align, selection: ids, in: paths) }
    }

    /// 選取的 shape 裡的 path
    var selectedPathIds : [UUID] {
        layerTool.selectedShapes.compactMap { ($0 as? ShapePath)?.id }
    }
}
