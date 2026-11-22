//
//  Anchor.swift
//  Accompany
//

import Foundation
import simd

// 鋼筆工具的錨點：自己的一塊平面 + 平面上兩根把手。編輯用它，畫的時候再轉成 cubic（見 Docs/PathEditing.md）。
// 平面存成 origin + rot，跟 Transform 一樣：rot 只有旋轉，不會偷偷帶進縮放、歪斜。
// 把手存平面上的 2D 偏移：拖錨點時把手自動跟著走。錨點和兩根把手三個點一定共面，所以不會丟資訊；
// 兩根把手共線時光看點算不出平面（欠定），rot 就是那份幾何給不出來、要記住的資訊。
struct Anchor: Identifiable {
    let id = UUID()      // 身分，插入點之後選取也不會指歪
    var origin: Vec3
    // 平面座標只有 Anchor 自己懂，外面拿不到，就不會拿去當成別的空間用。
    // 要讀寫把手走 inPoint / outPoint / setHandles，都是相對同一個空間的 3D 點。
    private var rot   = Quat.identity   // identity = XY 平面，法向量 +Z
    private var `in`  : Vec2?           // nil = 這一邊是直線（把手收起來）
    private var out   : Vec2?
    var mode  = Mode.corner

    // 兩根把手怎麼連動。連動還沒做，先都當 corner。
    enum Mode { case corner, smooth, symmetric }

    init(origin: Vec3) { self.origin = origin }

    // 把手給空間裡的偏移，平面自己找。
    init(origin: Vec3, in a: Vec3?, out b: Vec3?) {
        self.origin = origin
        setHandles(in: a, out: b)
    }

    // Unity 的 transform.forward / right：讀的時候當平面想，存的只有 rot。
    var normal: Vec3 { rot * Vec3(0, 0, 1) }
    var right : Vec3 { rot * Vec3(1, 0, 0) }

    // 把手在空間裡的位置。
    var inPoint : Vec3? { `in`.map(point) }
    var outPoint: Vec3? { out.map(point) }

    func point(_ v: Vec2) -> Vec3 { origin + rot * Vec3(v.x, v.y, 0) }

    // 把手的新偏移（空間裡、相對 origin）。把手留在給的位置，平面轉最少的量把它們包進去：
    //   兩根不共線  平面就是它們兩個撐出來的那一塊（翻成跟原本同一面）
    //   共線或一根  平面繞著那條線轉，盡量不動
    mutating func setHandles(in a: Vec3?, out b: Vec3?) {
        let n = normal
        var m = n
        if let a, let b, simd_length(a.cross(b)) > 1e-9 {
            m = simd_normalize(a.cross(b))
            if m.dot(n) < 0 { m = -m }
        } else if let d = [a, b].compactMap({ $0 }).first(where: { simd_length($0) > 1e-9 }) {
            let u = simd_normalize(d)
            m = n - u * n.dot(u)                                         // 原本的法向量去掉沿著把手的部分
            if simd_length(m) < 1e-9 { m = right - u * right.dot(u) }    // 把手正對法向量：改拿 right 來決定
            m = simd_normalize(m)
        }
        // 每幀都疊一次，長度會慢慢漂離 1，帶進縮放、把手越拉越遠，所以每次都 normalize。
        rot = simd_normalize(Quat(from: n, to: m) * rot)
        `in` = a.map(local)
        out  = b.map(local)
    }

    // 空間裡的偏移 → 平面上的座標。點本來就在平面上，丟掉的 z 是 0。
    private func local(_ v: Vec3) -> Vec2 {
        let l = rot.inverse * v
        return Vec2(l.x, l.y)
    }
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
        if a.outPoint == nil && b.inPoint == nil { return .line(to: b.origin) }
        return .cubic(c1: a.outPoint ?? a.origin, c2: b.inPoint ?? b.origin, end: b.origin)
    }

    var cmds: [PathCommand3] {
        guard let first = anchors.first else { return [] }
        var cmds = [PathCommand3.move(to: first.origin)]
        for (a, b) in zip(anchors, anchors.dropFirst()) { cmds.append(Self.segment(a, b)) }
        if closed {
            if let last = anchors.last { cmds.append(Self.segment(last, first)) }
            cmds.append(.close)
        }
        return cmds
    }
}

extension Contour {
    // 第 a 個錨點往前走的方向：有 out 就是 out，沒有就是 in 的反方向，都沒有（直線）就朝下一個錨點、
    // 再沒有就從上一個錨點過來的方向。只有一個點又沒把手的話是 nil。
    func tangent(at a: Int) -> Vec3? {
        let anchor = anchors[a]
        if let o = anchor.outPoint { return o - anchor.origin }
        if let i = anchor.inPoint  { return anchor.origin - i }
        let n = anchors.count
        guard n > 1 else { return nil }
        if a + 1 < n || closed { return anchors[(a + 1) % n].origin - anchor.origin }
        return anchor.origin - anchors[a - 1].origin
    }
}
