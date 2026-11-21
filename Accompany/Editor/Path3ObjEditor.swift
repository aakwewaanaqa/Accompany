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
    // 先算錨點的新位置，把手的新位置減掉它就是新的偏移：只拖錨點時把手跟著走，
    // 錨點和把手一起被 G 時把手也只動一次。
    mutating func sceneGUI(_ ctx: HandleContext) {
        for p in paths.indices {
            for c in paths[p].contours.indices {
                for a in paths[p].contours[c].anchors.indices {
                    var anchor = paths[p].contours[c].anchors[a]
                    anchor.pos = ctx.point(HandleID(anchor: anchor.id, slot: .pos), anchor.pos)
                    for slot in [HandleID.Slot.in, .out] {
                        let key: WritableKeyPath<Anchor, Vec3?> = slot == .in ? \.in : \.out
                        guard let offset = anchor[keyPath: key] else { continue }
                        let end = ctx.point(HandleID(anchor: anchor.id, slot: slot), anchor.pos + offset)
                        ctx.line(anchor.pos, end)
                        anchor[keyPath: key] = end - anchor.pos
                    }
                    paths[p].contours[c].anchors[a] = anchor
                }
            }
        }
    }
}

// 物件裡的哪一個點：哪個錨點的哪一格。用 Anchor.id，插入、刪除別的點也不會指歪。
struct HandleID: Hashable {
    enum Slot: Hashable { case pos, `in`, out }
    var anchor: Anchor.ID
    var slot  : Slot
}
