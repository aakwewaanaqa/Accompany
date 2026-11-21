//
//  Path.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import Foundation

struct Path3 {
    var contours: [Contour] = [
        Contour(anchors: [Anchor(origin: Vec3(-10, 0, 0)), Anchor(origin: Vec3(10, 0, 0)), Anchor(origin: Vec3(0, 10, 0))],
                closed: true)
    ]

    // 畫的時候用的 SVG 式指令，每條 contour 從 move 開始。
    var cmds: [PathCommand3] { contours.flatMap(\.cmds) }
}

extension Path3 {
    // 攤平成折線：每個 move 開一條新的，cubic 一直對半切到夠平，close 接回這條的起點。
    // 透視投影不保持貝茲曲線，所以要在 3D 先切段再投影，不能投影控制點再交給 SwiftUI 畫曲線。
    // isFlat 由呼叫的人給：Path3 不知道相機，「夠平」要看投影到螢幕上的樣子才算數。
    func polylines(isFlat: (_ p0: Vec3, _ c1: Vec3, _ c2: Vec3, _ p3: Vec3) -> Bool) -> [[Vec3]] {
        var result: [[Vec3]] = []
        var current: [Vec3] = []
        for cmd in cmds {
            switch cmd {
            case .move(let p):
                if current.count > 1 { result.append(current) }
                current = [p]
            case .line(let p):
                current.append(p)
            case .cubic(let c1, let c2, let e):
                guard let p0 = current.last else { current = [e]; continue }
                Self.flatten(p0, c1, c2, e, depth: 0, isFlat, into: &current)
            case .close:
                if let first = current.first { current.append(first) }
                if current.count > 1 { result.append(current) }
                current = current.last.map { [$0] } ?? []   // close 之後接著畫，從起點出發
            }
        }
        if current.count > 1 { result.append(current) }
        return result
    }

    // de Casteljau 在 t = 0.5 對半切，兩半各自再判斷。最多切 10 層（1024 段），避免 isFlat 一直說不。
    private static func flatten(_ p0: Vec3, _ c1: Vec3, _ c2: Vec3, _ p3: Vec3, depth: Int,
                                _ isFlat: (Vec3, Vec3, Vec3, Vec3) -> Bool, into out: inout [Vec3]) {
        if depth >= 10 || isFlat(p0, c1, c2, p3) {
            out.append(p3)
            return
        }
        let a = (p0 + c1) / 2, b = (c1 + c2) / 2, c = (c2 + p3) / 2
        let d = (a + b) / 2,   e = (b + c) / 2
        let m = (d + e) / 2
        flatten(p0, a, d, m,  depth: depth + 1, isFlat, into: &out)
        flatten(m,  e, c, p3, depth: depth + 1, isFlat, into: &out)
    }
}

extension Path3 {
    // 扭轉的花：每片花瓣是一條只有一個錨點的封閉線，從中心出去再回來。
    // 兩根把手分在花瓣兩側，一根往 +Z 抬、一根往 −Z 壓，花瓣就像螺旋槳葉片一樣扭過去。
    static func twistedFlower(petals: Int = 5, radius: Double = 30, twist: Double = 20) -> Path3 {
        let z = Vec3(0, 0, 1)
        let contours = (0..<petals).map { k in
            let a = Double(k) / Double(petals) * 2 * .pi
            let r = Vec3(cos(a), sin(a), 0)       // 往外
            let t = Vec3(-sin(a), cos(a), 0)      // 花瓣寬的方向
            let petal = Anchor(origin: .zero,
                               in : r * radius * 1.3 + t * radius * 0.6 - z * twist,
                               out: r * radius * 1.3 - t * radius * 0.6 + z * twist)
            return Contour(anchors: [petal], closed: true)
        }
        return Path3(contours: contours)
    }
}
