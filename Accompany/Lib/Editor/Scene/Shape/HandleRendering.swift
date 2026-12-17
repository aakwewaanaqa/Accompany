//
//  Handle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

enum HandleRendering {
    static let handleStyle                  = ArtStyle()   // .primary：淺色模式黑、深色模式白
    static let selectedHandleStyle          = ArtStyle(fillColor: Color(nsColor: .controlAccentColor))
    static let diamondHandleSize   : Double = 15
    static let tipHandleRadius     : Double = 4     // 曲線柄端點的小圓點
}

extension Path {
    mutating func drawDiamondHandle(_ center: CVec2<Space.Canvas>) -> Void {
        let size  = HandleRendering.diamondHandleSize
        let top   = center - [0, (size / 2)].cv2()
        let bot   = center + [0, (size / 2)].cv2()
        let left  = center - [(size / 2), 0].cv2()
        let right = center + [(size / 2), 0].cv2()
        
        self.move(to: top.cg)
        self.addLine(to: right.cg)
        self.addLine(to: bot.cg)
        self.addLine(to: left.cg)
        self.closeSubpath()
    }
}

extension GraphicsContext {
    /// 落地線：從 anchor 垂直往下到 y = 0 的虛線，地面那端畫一個小點。
    /// 先畫這個再畫 handle，handle 才會蓋在上面。
    func drawDropLine(_ s: Siseon, _ rc: RenderContext, _ color: Color) {
        guard abs(s.world.y) > 0.001,                       // 已經在地上就不用畫
              let top    = s.canv,
              let ground = rc.siseon(s.world.set(y: 0)).canv // 地面點在相機後面就不畫
        else { return }

        let c = color.opacity(0.5 * rc.fade(s))
        let line = Path { p in
            p.move(to: top.cg)
            p.addLine(to: ground.cg)
        }
        stroke(line, with: .color(c), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

        let r   = 2.5
        let dot = Path(ellipseIn: CGRect(x: ground.x - r, y: ground.y - r, width: r * 2, height: r * 2))
        fill(dot, with: .color(c))
    }
}

@MainActor
extension HandleRendering {
    /// 一串 CurveAnchor 的把手：錨點（菱形）＋柄端點（小圓）＋柄的線（只畫、不能點）。
    /// 先畫線墊底 → 柄端點 → 錨點最上層；回傳順序錨點在前，重疊時點擊優先選到錨點。
    /// ShapeCurve 和 ShapePath 共用
    static func curveAnchors(_ curveAnchors: [CurveAnchorObject], _ rc: RenderContext) -> [RenderedHandle] {
        guard let ctx = rc.ctx else { return [] }

        struct Point {
            let anchor : IdH<AnchorObject>
            let siseon : Siseon
            let canv   : CVec2<Space.Canvas>
        }
        
        func point(_ a: IdH<AnchorObject>?) -> Point? {
            guard
                let a,
                let s = rc.trySiseon(a.get()?.pos),
                let c = s.canv
            else { return nil }
            return Point(anchor: a, siseon: s, canv: c)
        }

        let handle   = rc.style(HandleRendering.handleStyle)
        let selected = rc.style(HandleRendering.selectedHandleStyle)
        let stroke   = StrokeStyle(lineWidth: 1, lineCap: .round, lineJoin: .round)

        func draw(_ p: Point, _ shape: Path) {
            let fade = rc.fade(p.siseon)
            if Router.s.anchorTool.hasSelected(p.anchor.id) {
                ctx.fill(shape, with: .color((selected.fillColor?.color ?? .clear).opacity(fade)))
            }
            ctx.stroke(shape, with: .color(handle.strokeColor.color.opacity(fade)), style: stroke)
        }

        var currents : [Point] = []
        var tips     : [Point] = []
        var marks : [(Point, HandleRole)] = []      // 柄端點下方的 nikud 小點
        for ca in curveAnchors {
            guard let cur = point(ca.current) else { continue }
            let backTip  = point(ca.back)
            let forthTip = point(ca.forth)
            let ts = [backTip, forthTip].compactMap { $0 }
            if let backTip  { marks.append((backTip,  .back)) }
            if let forthTip { marks.append((forthTip, .forth)) }
            // ① 柄的線（墊底）
            for t in ts {
                let line = Path { p in
                    p.move(to: cur.canv.cg)
                    p.addLine(to: t.canv.cg)
                }
                let fade = min(rc.fade(cur.siseon), rc.fade(t.siseon))
                ctx.stroke(line, with: .color(handle.strokeColor.color.opacity(0.6 * fade)), lineWidth: 1)
                ctx.drawDropLine(t.siseon, rc, handle.strokeColor.color)
            }
            ctx.drawDropLine(cur.siseon, rc, handle.strokeColor.color)
            currents.append(cur)
            tips += ts
        }

        // ② 柄端點：小圓
        let r = HandleRendering.tipHandleRadius
        for t in tips {
            draw(t, Path(ellipseIn: CGRect(x: t.canv.x - r, y: t.canv.y - r, width: r * 2, height: r * 2)))
        }
        // ②' 小點標出是哪一根：back = 一點、forth = 兩點（像 nikud，畫在圓的正下方）
        for (t, role) in marks {
            let dot = 1.5, below = t.canv.y + r + 4
            let xs : [Double] = role == .back ? [t.canv.x] : [t.canv.x - 2.5, t.canv.x + 2.5]
            let fade = rc.fade(t.siseon)
            for x in xs {
                ctx.fill(Path(ellipseIn: CGRect(x: x - dot, y: below - dot, width: dot * 2, height: dot * 2)),
                         with: .color(handle.strokeColor.color.opacity(fade)))
            }
        }
        // ③ 錨點：菱形，蓋在最上面
        for c in currents {
            draw(c, Path { $0.drawDiamondHandle(c.canv) })
        }

        return (currents + tips).map {
            RenderedHandle(anchor: $0.anchor, pos: $0.canv)
        }
    }
}

/// 把手在 path 點上的角色。符號跟畫面上一致：錨點菱形、back 柄一點、forth 柄兩點
enum HandleRole {
    case anchor, back, forth

    var mark  : String { switch self { case .anchor: "◆"; case .back: "·"; case .forth: "··" } }
    var label : String { switch self { case .anchor: "anchor"; case .back: "back"; case .forth: "forth" } }

    /// 每個把手（AnchorObject id）→ 第幾個點、什麼角色。同一個點出現兩次（封閉）時取第一次
    static func roles(_ curveAnchors: [CurveAnchorObject]) -> [UUID: (index: Int, role: HandleRole)] {
        var result : [UUID: (index: Int, role: HandleRole)] = [:]
        for (i, ca) in curveAnchors.enumerated() {
            let pairs : [(IdH<AnchorObject>?, HandleRole)] = [(ca.current, .anchor), (ca.back, .back), (ca.forth, .forth)]
            for (h, role) in pairs {
                if let h, result[h.id] == nil { result[h.id] = (i, role) }
            }
        }
        return result
    }
}
