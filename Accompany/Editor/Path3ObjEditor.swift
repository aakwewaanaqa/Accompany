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
    // 每個點都帶著方向：錨點朝曲線往前走的方向（切線），把手朝離開錨點的方向。
    // 疊在同一處的點（例如花心的五個錨點）就會各指各的花瓣，數得出有幾個、認得出是誰。
    // 先算錨點的新位置，把手跟著它走；把手被拖了才交給 setHandles 重找平面，沒動就不碰，免得誤差累積。
    // 鍵盤走選取：把手往上是它的錨點，錨點往 in / out 是它的把手（收起來的不算）；所有錨點整個物件串成一串，花心五個分屬不同花瓣的錨點也走得到。
    mutating func sceneGUI(_ ctx: HandleContext) {
        var chain: [HandleID] = []
        for p in paths.indices {
            for c in paths[p].contours.indices {
                let contour = paths[p].contours[c]
                for a in contour.anchors.indices {
                    var anchor = contour.anchors[a]
                    anchor.origin = ctx.point(HandleID(anchor: anchor.id, slot: .origin), anchor.origin,
                                              facing: contour.tangent(at: a))
                    let i = anchor.inPoint.map  { ctx.point(HandleID(anchor: anchor.id, slot: .in),  $0, facing: $0 - anchor.origin) }
                    let o = anchor.outPoint.map { ctx.point(HandleID(anchor: anchor.id, slot: .out), $0, facing: $0 - anchor.origin) }
                    for end in [i, o].compactMap({ $0 }) { ctx.line(anchor.origin, end) }
                    let key = HandleID(anchor: anchor.id, slot: .origin)
                    chain.append(key)
                    for (slot, dir, handle) in [(HandleID.Slot.in, Walk.in, i), (.out, .out, o)] where handle != nil {
                        let h = HandleID(anchor: anchor.id, slot: slot)
                        ctx.walk(h, .up, to: key)
                        ctx.walk(key, dir, to: h)
                    }
                    if i != anchor.inPoint || o != anchor.outPoint {
                        anchor.setHandles(in: i.map { $0 - anchor.origin }, out: o.map { $0 - anchor.origin })
                    }
                    paths[p].contours[c].anchors[a] = anchor
                }
            }
        }
        ctx.chain(chain)
    }
}

// 物件裡的哪一個點：哪個錨點的哪一格。用 Anchor.id，插入、刪除別的點也不會指歪。
struct HandleID: Hashable {
    enum Slot: Hashable { case origin, `in`, out }
    var anchor: Anchor.ID
    var slot  : Slot
}
