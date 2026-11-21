//
//  PathCommand3.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//


enum PathCommand3 {
    case move (to: Vec3)
    case line (to: Vec3)
    case cubic(c1: Vec3, c2: Vec3, end: Vec3)
    case close
}

extension PathCommand3 {
    // 一筆指令裡的哪一格點。
    enum Slot: Hashable { case c1, c2, end }

    // 這筆指令有哪些點；.close 沒有點，所以也不會有指向它的 Slot。
    var points: [(slot: Slot, pos: Vec3)] {
        switch self {
        case .move(let p), .line(let p): [(.end, p)]
        case .cubic(let c1, let c2, let e): [(.c1, c1), (.c2, c2), (.end, e)]
        case .close: []
        }
    }

    // 換掉其中一格，其他照舊。指令沒有那一格就原樣回傳。
    func moving(_ slot: Slot, to p: Vec3) -> PathCommand3 {
        switch (self, slot) {
        case (.move, .end): .move(to: p)
        case (.line, .end): .line(to: p)
        case (.cubic(_, let c2, let e), .c1): .cubic(c1: p, c2: c2, end: e)
        case (.cubic(let c1, _, let e), .c2): .cubic(c1: c1, c2: p, end: e)
        case (.cubic(let c1, let c2, _), .end): .cubic(c1: c1, c2: c2, end: p)
        default: self
        }
    }
}
