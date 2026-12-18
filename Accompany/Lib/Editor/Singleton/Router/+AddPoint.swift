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

        // 先在 mutate 外讀好：選了「剛好一條」、而且沒鎖滿的 path 才接上去；否則新建
        let shapes = layerTool.selectedShapes
        let target = shapes.count == 1 ? (shapes.first as? ShapePath).flatMap { $0.isFull ? nil : $0 } : nil

        let anchor = AnchorObject(pos.raw)
        let point  = CurveAnchorObject(current: anchor.idh)
        let newPath = target == nil ? ShapePath(points: [point.idh]) : nil

        Repo.s.mutate { s in
            s.objects += [anchor, point] as [any StageObject]
            if let target,
               let i = s.objects.firstIndex(where: { $0.id == target.id }),
               var path = s.objects[i] as? ShapePath {
                path.points.append(point.idh)
                s.objects[i] = path
            }
            if let newPath { s.objects.append(newPath) }
        }

        if let newPath { layerTool.selectionIds = [newPath.id] }
        anchorTool.selectionIds = [anchor.id]
    }

    /// z：選了剛好一條 path → 切換封閉／開放（跟 SVG 的 Z 指令同名）
    func toggleClosed() {
        let shapes = layerTool.selectedShapes
        guard shapes.count == 1, let path = shapes.first as? ShapePath else { return }
        Repo.s.mutate { s in
            guard let i = s.objects.firstIndex(where: { $0.id == path.id }),
                  var p = s.objects[i] as? ShapePath else { return }
            p.closed.toggle()
            s.objects[i] = p
        }
    }
}
