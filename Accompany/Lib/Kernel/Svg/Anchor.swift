//
//  Anchor.swift
//  Accompany
//

import Foundation

// 鋼筆工具的錨點：位置 + 進出兩根把手。編輯用它，畫的時候再轉成 cubic（見 Docs/PathEditing.md）。
// 把手存相對錨點的偏移：拖錨點時把手自動跟著走，焊接維持形狀也靠它。
struct Anchor: Identifiable {
    let id = UUID()      // 身分，插入點之後選取也不會指歪
    var pos : Vec3
    var `in`: Vec3?      // nil = 這一邊是直線（把手收起來）
    var out : Vec3?
    var mode = Mode.corner

    // 兩根把手怎麼連動。連動還沒做，先都當 corner。
    enum Mode { case corner, smooth, symmetric }
}

// 一條連續的線：一串錨點，頭尾接不接起來。
// 封閉時第一個點的 in、最後一個點的 out 才有用；只有一個點的封閉線就是一片花瓣。
struct Contour {
    var anchors: [Anchor]
    var closed = false
}

extension Contour {
    // a 到 b 這一段：兩邊都沒把手就是直線，有一邊有就是 cubic，沒有的那邊控制點落在錨點上。
    static func segment(_ a: Anchor, _ b: Anchor) -> PathCommand3 {
        if a.out == nil && b.in == nil { return .line(to: b.pos) }
        return .cubic(c1: a.pos + (a.out ?? .zero), c2: b.pos + (b.in ?? .zero), end: b.pos)
    }

    var cmds: [PathCommand3] {
        guard let first = anchors.first else { return [] }
        var cmds = [PathCommand3.move(to: first.pos)]
        for (a, b) in zip(anchors, anchors.dropFirst()) { cmds.append(Self.segment(a, b)) }
        if closed {
            if let last = anchors.last { cmds.append(Self.segment(last, first)) }
            cmds.append(.close)
        }
        return cmds
    }
}
