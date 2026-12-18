//
//  Router+AddPoint.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// a：在游標位置加一個點。深度 = 穿過目前焦點、正對相機的平面（跟 g 拖曳同一個平面）。
    /// 選了一條 path → 接在尾端；沒選 → 新建一條 path 並選取它。新點一律是沒有柄的角點。
    /// 加完選取新點 → 焦點移到它身上，下一個點跟它同深度，可以一路畫下去
    func addPoint(at canv: CVec2<Space.Canvas>) {
        let rc = canvasTool.rc                    // 上一幀的相機、畫布大小、焦點
        guard let pos = HandleKind.free.solve(rc.focus, canv, rc) else { return }   // 求不出來（視線跟平面平行）→ 不加

        // 選了剛好一條 path 才可能接上去（鎖滿的話 Stage.addPoint 會改成新建）
        let target = selectedPath?.id
        let added  = Repo.s.mutate { $0.addPoint(pos, to: target) }

        if let newPath = added.newPath { layerTool.selectionIds = [newPath] }
        anchorTool.selectionIds = [added.anchor]
    }

    /// z：選了剛好一條 path → 切換封閉／開放（跟 SVG 的 Z 指令同名）
    func toggleClosed() {
        guard let path = selectedPath else { return }
        Repo.s.mutate { $0.toggleClosed(path.id) }
    }

    /// 剛好選了一條 path → 它；沒選或選了好幾個 → nil
    var selectedPath : ShapePath? {
        let shapes = layerTool.selectedShapes
        return shapes.count == 1 ? shapes.first as? ShapePath : nil
    }
}
