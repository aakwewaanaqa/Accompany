//
//  ShapeCurve.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/8.
//

import Foundation
import SwiftUI

struct ShapeCurve    : StageObject, StageShape, ShapeRenderable {
    var id           : UUID = UUID()
    var editorHidden : Bool = false
    var node         : IdH<StageNode>?
    var anchorA      : IdH<CurveAnchorObject>
    var anchorB      : IdH<CurveAnchorObject>
    var style        : CArtStyle = CArtStyle()
    
    func renderShape(_ rc: RenderContext) -> [Path] {
        guard
            let ctx  = rc.ctx,
            let node = node?.get(),
            let aA   = anchorA.get(),
            let aB   = anchorB.get()
        else { return [] }

        func clip(_ anchor: IdH<AnchorObject>?) -> CVec3<Space.Clip>? {
            node.siseon(anchor, rc)?.clip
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

        ctx.fill  (path, with: .color(style.fillColor.color))
        ctx.stroke(path, with: .color(style.strokeColor.color), lineWidth: style.strokeWidth)

        return [path]
    }
}
