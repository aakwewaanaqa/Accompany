//
//  SVGExport.swift
//  Accompany
//

import Foundation

/// 場景 → 單張 SVG（從場景裡的一台 CameraObject 看出去）。
/// 純函式：不碰 Repo.s／GraphicsContext，之後 CLI 也能直接用。
/// 只輸出使用者畫的 path；grid、axis 這類編輯輔助不輸出。
/// 曲線先輸出折線（取樣跟畫面一樣）：透視下貝茲曲線不保形，cubic 擬合之後再做。
@MainActor
enum SVGExport {
    static func render(_ stage: Stage, camera: CameraObject) -> String {
        let cam  = camera.camera
        let size = CVec2<Space.Canvas>(raw: [Double(camera.width), Double(camera.height)])
        let byId = Dictionary(stage.objects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        func world(_ id: UUID?) -> CVec3<Space.World>? {
            id.flatMap { (byId[$0] as? AnchorObject)?.pos }
        }
        func curveAnchor(_ id: UUID) -> CurveAnchorObject? { byId[id] as? CurveAnchorObject }
        func clip(_ p: CVec3<Space.World>) -> CVec3<Space.Clip> { cam.clip(cam.view(p)) }
        func canvas(_ c: CVec3<Space.Clip>) -> CVec2<Space.Canvas>? { cam.proj(c)?.toCanvas(size) }

        let paths : [String] = stage.objects.compactMap { obj in
            switch obj {
            case let path as ShapePath where !path.editorHidden:
                guard let samples = path.clipPolyline(cam, curveAnchor, { world($0) }) else { return nil }
                return element(samples.compactMap(canvas), path.style, closed: path.closed)

            default:
                return nil
            }
        }

        let w = camera.width, h = camera.height
        let header = #"<svg xmlns="http://www.w3.org/2000/svg" width="\#(w)" height="\#(h)" viewBox="0 0 \#(w) \#(h)">"#
        return ([header] + paths.map { "  " + $0 } + ["</svg>"]).joined(separator: "\n") + "\n"
    }

    /// 一條折線 → <path>
    static func element(_ points: [CVec2<Space.Canvas>], _ style: CArtStyle, closed: Bool = false) -> String? {
        guard let first = points.first, points.count >= 2 else { return nil }
        let d = (["M \(num(first.x)) \(num(first.y))"]
                 + points.dropFirst().map { "L \(num($0.x)) \(num($0.y))" }
                 + (closed ? ["Z"] : [])).joined(separator: " ")

        var attrs = [#"d="\#(d)""#]
        if let fill = style.fillColor {
            attrs.append(#"fill="\#(hex(fill))""#)
            if fill.a < 1 { attrs.append(#"fill-opacity="\#(num(fill.a))""#) }
        } else {
            attrs.append(#"fill="none""#)
        }
        attrs.append(#"stroke="\#(hex(style.strokeColor))""#)
        if style.strokeColor.a < 1 { attrs.append(#"stroke-opacity="\#(num(style.strokeColor.a))""#) }
        attrs.append(#"stroke-width="\#(num(style.strokeWidth))""#)
        attrs.append(#"stroke-linecap="round" stroke-linejoin="round""#)
        return "<path " + attrs.joined(separator: " ") + "/>"
    }

    /// 小數最多兩位，去掉多餘的 0（1.50 → 1.5、2.00 → 2）
    static func num(_ x: Double) -> String {
        var s = String(format: "%.2f", x)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s == "-0" ? "0" : s
    }

    /// rgb 0…1 → #rrggbb（alpha 另外用 *-opacity 輸出）
    static func hex(_ c: CColor) -> String {
        func byte(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02x%02x%02x", byte(c.r), byte(c.g), byte(c.b))
    }
}
