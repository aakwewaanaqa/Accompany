//
//  ShapePath.swift
//  Accompany
//

import SwiftUI

/// 多個 anchor 串成的 3D path（像 SVG 的 path）：每一段是一條 3D cubic。
/// 第 i 段 = points[i] 的 current → forth 柄 → points[i+1] 的 back 柄 → current；兩個柄都沒有就是直線。
/// closed = 最後一點再接回第一點。
/// pointLimit = 鎖點數量（例如 2 = 線段）：滿了 a 不會接上去，刪錨點會整個 shape 一起刪
@MainActor
struct ShapePath     : StageObject, StageShape, ShapeRenderable {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "new path"
    var points       : [IdH<CurveAnchorObject>] = []
    var closed       : Bool   = false
    var style        : CArtStyle = CArtStyle()
    var pointLimit   : Int?   = nil      // nil = 不限；舊檔沒有這個欄位 → nil

    /// 鎖了點數而且已經滿了
    var isFull : Bool { pointLimit.map { points.count >= $0 } ?? false }

    typealias Segment = (p0: CVec3<Space.World>, p1: CVec3<Space.World>?, p2: CVec3<Space.World>?, p3: CVec3<Space.World>)

    /// 每一段的四個控制點（World）。找點的方式由呼叫端給：畫面走 IdH.get()，SVG 走 stage 字典。
    /// 少於兩點、或有點找不到 → nil
    func segments(
        _ curveAnchor : (UUID) -> CurveAnchorObject?,
        _ world       : (UUID) -> CVec3<Space.World>?
    ) -> [Segment]? {
        let cas = points.compactMap { curveAnchor($0.id) }
        guard cas.count == points.count, cas.count >= 2 else { return nil }

        var pairs = Array(zip(cas, cas.dropFirst()))
        if closed { pairs.append((cas.last!, cas.first!)) }

        var result : [Segment] = []
        for (a, b) in pairs {
            guard let p0 = world(a.current.id), let p3 = world(b.current.id) else { return nil }
            result.append((p0, a.forth.flatMap { world($0.id) }, b.back.flatMap { world($0.id) }, p3))
        }
        return result
    }

    /// 投影後的整條折線（clip 空間），段跟段接起來。有一段在相機後面就整條不畫（跟 ShapeCurve 一樣）
    func clipPolyline(
        _ camera      : Camera,
        _ curveAnchor : (UUID) -> CurveAnchorObject?,
        _ world       : (UUID) -> CVec3<Space.World>?
    ) -> [CVec3<Space.Clip>]? {
        guard let segs = segments(curveAnchor, world) else { return nil }
        var result : [CVec3<Space.Clip>] = []
        for s in segs {
            guard let samples = RationalCurve.segment(camera, style.curveSample, s.p0, s.p1, s.p2, s.p3) else { return nil }
            result += result.isEmpty ? samples : Array(samples.dropFirst())   // 接點不重複
        }
        return result
    }

    func renderShape(_ rc: RenderContext) -> [Path] {
        guard
            let ctx  = rc.ctx,
            let clip = clipPolyline(rc.camera,
                                    { IdH<CurveAnchorObject>(id: $0).get() },
                                    { IdH<AnchorObject>(id: $0).get()?.pos })
        else { return [] }

        let points = clip.compactMap { rc.camera.proj($0)?.toCanvas(rc.size).cg }
        let path   = Path { p in
            p.addLines(points)
            if closed { p.closeSubpath() }
        }
        if let fill = style.fillColor {
            ctx.fill(path, with: .color(fill.color))
        }
        ctx.stroke(path, with: .color(style.strokeColor.color),
                   style: StrokeStyle(lineWidth: style.strokeWidth, lineCap: .round, lineJoin: .round))
        return [path]
    }
}

extension ShapePath : AnchorRenderable {
    func renderAnchors(_ rc: RenderContext) -> [RenderedHandle] {
        HandleRendering.curveAnchors(points.compactMap { $0.get() }, rc)
    }

    /// 每個 CurveAnchor：錨點、back 柄、forth 柄
    var anchors : [IdH<AnchorObject>] {
        points
            .compactMap { $0.get() }
            .flatMap { [$0.current, $0.back, $0.forth].compactMap { $0 } }
    }
}

extension ShapePath {
    var anchorRoles : [UUID: (index: Int, role: HandleRole)] {
        HandleRole.roles(points.compactMap { $0.get() })
    }
}

extension ShapePath : StyleOwner {}
