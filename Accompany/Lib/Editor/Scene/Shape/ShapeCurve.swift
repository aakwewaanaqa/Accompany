//
//  ShapeCurve.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/8.
//

import Foundation
import SwiftUI

struct ShapeCurve    : StageObject, StageShape, ShapeRenderable {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "new curve"
    var anchorA      : IdH<CurveAnchorObject>
    var anchorB      : IdH<CurveAnchorObject>
    var style        : CArtStyle = CArtStyle()
    
    func renderShape(_ rc: RenderContext) -> [Path] {
        guard
            let ctx  = rc.ctx,
            let aA   = anchorA.get(),
            let aB   = anchorB.get()
        else { return [] }

        func clip(_ anchor: IdH<AnchorObject>?) -> CVec3<Space.Clip>? {
            rc.trySiseon(anchor?.get()?.pos)?.clip
        }

        guard
            let p0 = clip(aA.current),
            let p3 = clip(aB.current)
        else { return [] }

        let rational = RationalCurve(style.curveSample, p0, clip(aA.forth), clip(aB.back), p3)
        // 有控制點太近（甚至在相機後面）→ 整條不畫
        guard !rational.tooNear(rc) else { return [] }

        // 控制點都在近裁面前方 → 凸包保證所有 sample 的 w > 0，proj 不會是 nil
        let points = rational.samples.compactMap { rc.camera.proj($0)?.toCanvas(rc.size).cg }
        let path   = Path { $0.addLines(points) }

        if let fill = style.fillColor {
            ctx.fill(path, with: .color(fill.color))
        }
        ctx.stroke(path, with: .color(style.strokeColor.color), lineWidth: style.strokeWidth)

        return [path]
    }
}

extension ShapeCurve : AnchorRenderable {
    /// 錨點（菱形）＋柄端點（小圓）＋柄的線（只畫、不能點）。
    /// 先畫線墊底 → 柄端點 → 錨點最上層；回傳順序錨點在前，重疊時點擊優先選到錨點。
    /// 目前每個點各拖各的：拖錨點柄不會跟著走（之後 DragTarget 再做連動）
    func renderAnchors(_ rc: RenderContext) -> [RenderedHandle] {
        guard
            let ctx   = rc.ctx,
            let aA    = anchorA.get(),
            let aB    = anchorB.get()
        else { return [] }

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
        let stroke   = StrokeStyle(lineWidth: style.strokeWidth, lineCap: .round, lineJoin: .round)

        func draw(_ p: Point, _ shape: Path) {
            let fade = rc.fade(p.siseon)
            if Router.s.anchorTool.hasSelected(p.anchor.id) {
                ctx.fill(shape, with: .color((selected.fillColor?.color ?? .clear).opacity(fade)))
            }
            ctx.stroke(shape, with: .color(handle.strokeColor.color.opacity(fade)), style: stroke)
        }

        var currents : [Point] = []
        var tips     : [Point] = []
        for ca in [aA, aB] {
            guard let cur = point(ca.current) else { continue }
            let ts = [ca.back, ca.forth].compactMap(point)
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
        // ③ 錨點：菱形，蓋在最上面
        for c in currents {
            draw(c, Path { $0.drawDiamondHandle(c.canv) })
        }

        return (currents + tips).map {
            RenderedHandle(anchor: $0.anchor, pos: $0.canv)
        }
    }
}

extension ShapeCurve {
    /// 每個 CurveAnchor：錨點、back 柄、forth 柄
    var anchors : [IdH<AnchorObject>] {
        [anchorA, anchorB]
            .compactMap { $0.get() }
            .flatMap { [$0.current, $0.back, $0.forth].compactMap { $0 } }
    }
}
