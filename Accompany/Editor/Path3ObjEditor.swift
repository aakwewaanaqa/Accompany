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
    mutating func sceneGUI(_ ctx: HandleContext) {
        for p in paths.indices {
            for c in paths[p].cmds.indices {
                for (slot, pos) in paths[p].cmds[c].points {
                    let new = ctx.point(HandleID(path: p, cmd: c, slot: slot), pos)
                    if new != pos { paths[p].cmds[c] = paths[p].cmds[c].moving(slot, to: new) }
                }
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
