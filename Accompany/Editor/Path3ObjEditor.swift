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
}
