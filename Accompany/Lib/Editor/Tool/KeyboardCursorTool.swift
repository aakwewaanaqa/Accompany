//
//  KeyboardCursorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

@Observable
final class KeyboardCursorTool : Tool {
    var activated : Bool    = false
    var at        : CGPoint = CGPoint()   // 0...1 的比例，Overlay 才乘上畫面大小
    var size      : Double  = 8
    var color     : Color   = Color.accentColor

    // 鍵盤是一張 10×4 的格子，Shift 再接下面 4 排，整張 10×8 鋪滿畫面。
    private static let rows: [[Input.Key]] = [
        [.one, .two, .three, .four, .five, .six, .seven, .eight, .nine, .zero     ],
        [.q  , .w  , .e    , .r   , .t   , .y  , .u    , .i    , .o   , .p        ],
        [.a  , .s  , .d    , .f   , .g   , .h  , .j    , .k    , .l   , .semicolon],
        [.z  , .x  , .c    , .v   , .b   , .n  , .m    , .comma, .dot , .slash    ],
    ]
    
    // 箭頭微調。y 往下是正的（跟畫面一樣）。
    private static let moveKeys: [Input.Key : CGPoint] = [
        .upArrow    : CGPoint(x:  0, y: -1),
        .rightArrow : CGPoint(x:  1, y:  0),
        .downArrow  : CGPoint(x:  0, y:  1),
        .leftArrow  : CGPoint(x: -1, y:  0),
    ]

    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        guard case .key(let key, let shift) = e else {
            if e == .key(.enter, shift: false) {
                Router.s.broadcast(Click(point: CGPoint()))
                return true
            }
            return false
        }
        return false

//        if e == .key(.grave, shift: false) {   // ` 開關；按住不放不算
//            if !isRepeat { activated.toggle() }
//            return true
//        }
//        guard activated, case .key(let key, let shift) = e else { return false }
//
//        if let d = Self.moveKeys[key] {
//            let step = shift ? 0.02 : 0.002   // Shift 大步，跟 Figma 一樣
//            at = CGPoint(x: min(max(at.x + d.x * step, 0), 1),
//                         y: min(max(at.y + d.y * step, 0), 1))
//            return true
//        }
//
//        if let row = Self.rows.firstIndex(where: { $0.contains(key) }),
//           let col = Self.rows[row].firstIndex(of: key) {
//            at = CGPoint(x: Double(col) / 9, y: Double(row + (shift ? 4 : 0)) / 7)
//            return true
//        }
//
//        activated = false   // 格子外的鍵：關掉，照常往下傳
//        return false
    }

    struct Overlay : View {
        let tool: KeyboardCursorTool

        var body: some View {
            GeometryReader { g in
                if tool.activated {
                    let at   = CGPoint(x: tool.at.x * g.size.width, y: tool.at.y * g.size.height)
                    let size = tool.size
                    Path { p in
                        p.move   (to : CGPoint(x: at.x - size, y: at.y))
                        p.addLine(to : CGPoint(x: at.x + size, y: at.y))
                        p.move   (to : CGPoint(x: at.x       , y: at.y + size))
                        p.addLine(to : CGPoint(x: at.x       , y: at.y - size))
                    }
                    .stroke(tool.color, lineWidth: 2)
                }
            }
            .allowsHitTesting(false)
        }
    }
}
