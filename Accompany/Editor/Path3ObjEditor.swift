//
//  Path3ObjEditor.swift
//  Accompany
//

import SwiftUI

extension Path3Obj: ShapeEditor {
    var icon : String { "point.topleft.down.to.point.bottomright.curvepath" }
    var title: String { "路徑" }

    // 點在 Viewport 用 PathPersona 拖，Inspector 先只看有幾筆。
    static func fields(_ shape: Binding<Path3Obj>) -> some View {
        LabeledContent("指令數", value: "\(shape.wrappedValue.path.cmds.count)")
    }

    // 每條 path、每筆指令、每一格都是一個點。
    // 控制點畫一條線連回它的錨點，跟 Illustrator 一樣：c1 連上一個點，c2 連這筆的終點。
    mutating func sceneGUI(_ ctx: HandleContext) {
        for p in paths.indices {
            var last: Vec3?   // 上一筆指令的終點（目前的筆尖位置）
            for c in paths[p].cmds.indices {
                let cmd = paths[p].cmds[c]
                if case .cubic(let c1, let c2, let end) = cmd {
                    if let last { ctx.line(last, c1) }
                    ctx.line(end, c2)
                }
                for (slot, pos) in cmd.points {
                    let new = ctx.point(HandleID(path: p, cmd: c, slot: slot), pos)
                    if new != pos { paths[p].cmds[c] = paths[p].cmds[c].moving(slot, to: new) }
                }
                if let end = cmd.points.last(where: { $0.slot == .end })?.pos { last = end }
            }
        }
    }
}

// 物件裡的哪一個點：第幾條 path、第幾筆指令、哪一格。是地址不是身分證，插入點之後就會指歪。
struct HandleID: Hashable {
    var path: Int
    var cmd : Int
    var slot: PathCommand3.Slot
}
