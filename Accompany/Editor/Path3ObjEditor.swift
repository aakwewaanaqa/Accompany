//
//  Path3ObjEditor.swift
//  Accompany
//

import SwiftUI

extension Path3Obj: ShapeEditor {
    var icon : String { "point.topleft.down.to.point.bottomright.curvepath" }
    var title: String { "路徑" }

    // 點在 Viewport 用 PathPersona 拖，Inspector 先只看有幾個錨點。
    static func fields(_ shape: Binding<Path3Obj>) -> some View {
        LabeledContent("錨點數", value: "\(shape.wrappedValue.path.contours.map(\.anchors.count).reduce(0, +))")
    }

    // 每個錨點一個點，有把手的那一邊再多一個點，畫一條線連回錨點。
    // 先算錨點的新位置，把手跟著它走；把手被拖了才交給 setHandles 重找平面，沒動就不碰，免得誤差累積。
    mutating func sceneGUI(_ ctx: HandleContext) {
        for p in paths.indices {
            for c in paths[p].contours.indices {
                for a in paths[p].contours[c].anchors.indices {
                    var anchor = paths[p].contours[c].anchors[a]
                    anchor.origin = ctx.point(HandleID(anchor: anchor.id, slot: .origin), anchor.origin)
                    let i = anchor.inPoint.map  { ctx.point(HandleID(anchor: anchor.id, slot: .in),  $0) }
                    let o = anchor.outPoint.map { ctx.point(HandleID(anchor: anchor.id, slot: .out), $0) }
                    for end in [i, o].compactMap({ $0 }) { ctx.line(anchor.origin, end) }
                    if i != anchor.inPoint || o != anchor.outPoint {
                        anchor.setHandles(in: i.map { $0 - anchor.origin }, out: o.map { $0 - anchor.origin })
                    }
                    paths[p].contours[c].anchors[a] = anchor
                }
            }
        }
    }
}

// 物件裡的哪一個點：哪個錨點的哪一格。用 Anchor.id，插入、刪除別的點也不會指歪。
struct HandleID: Hashable {
    enum Slot: Hashable { case origin, `in`, out }
    var anchor: Anchor.ID
    var slot  : Slot
}
