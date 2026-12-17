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
    /// 畫法見 HandleRendering.curveAnchors。
    /// 目前每個點各拖各的：拖錨點柄不會跟著走（之後 DragTarget 再做連動）
    func renderAnchors(_ rc: RenderContext) -> [RenderedHandle] {
        guard
            let aA = anchorA.get(),
            let aB = anchorB.get()
        else { return [] }
        return HandleRendering.curveAnchors([aA, aB], rc)
    }
}

extension ShapeCurve {
    var anchorRoles : [UUID: (index: Int, role: HandleRole)] {
        HandleRole.roles([anchorA, anchorB].compactMap { $0.get() })
    }

    /// 每個 CurveAnchor：錨點、back 柄、forth 柄
    var anchors : [IdH<AnchorObject>] {
        [anchorA, anchorB]
            .compactMap { $0.get() }
            .flatMap { [$0.current, $0.back, $0.forth].compactMap { $0 } }
    }
}
