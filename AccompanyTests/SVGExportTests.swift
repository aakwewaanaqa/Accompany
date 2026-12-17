//
//  SVGExportTests.swift
//  AccompanyTests
//
//  場景 → SVG（純函式）：投影位置、哪些東西要輸出、樣式屬性
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("SVG 輸出")
struct SVGExportTests {

    // MARK: - 測試資料

    /// 相機在 (0, 0, 10) 看向原點，畫框 1920×1080、focal 1000
    func frontCamera() -> CameraObject {
        var view   = Camera()
        view.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        view.focal = 1000
        return CameraObject(name: "front", from: view)
    }

    /// 只有使用者的東西（沒有 grid／axis）的 Stage
    func stage(_ objects: [any StageObject]) -> Stage {
        var s = Stage()
        s.objects = objects
        return s
    }

    func line(_ a: Vec3, _ b: Vec3, style: CArtStyle = CArtStyle(), hidden: Bool = false) -> [any StageObject] {
        let pa = AnchorObject(a), pb = AnchorObject(b)
        let l  = ShapeLine(editorHidden: hidden, anchorA: pa.id.idh(AnchorObject.self),
                           anchorB: pb.id.idh(AnchorObject.self), style: style)
        return [pa, pb, l]
    }

    // MARK: - 解析輸出

    func paths(_ svg: String) -> [String] {
        svg.split(separator: "\n").map(String.init).filter { $0.contains("<path") }
    }

    func attr(_ path: String, _ name: String) -> String? {
        guard let r = path.range(of: " \(name)=\"") else { return nil }
        return String(path[r.upperBound...].prefix { $0 != "\"" })
    }

    /// d="M x y L x y ..." → 點
    func points(_ path: String) -> [(x: Double, y: Double)] {
        let nums = (attr(path, "d") ?? "").split(separator: " ").compactMap { Double($0) }
        return stride(from: 0, to: nums.count - 1, by: 2).map { (nums[$0], nums[$0 + 1]) }
    }

    // MARK: - 測試

    @Test("svg 標頭：畫框大小 = 相機的 width／height")
    func header() {
        var cam = frontCamera()
        cam.width = 800; cam.height = 600
        let svg = SVGExport.render(stage([]), camera: cam)
        #expect(svg.hasPrefix(#"<svg xmlns="http://www.w3.org/2000/svg" width="800" height="600" viewBox="0 0 800 600">"#))
        #expect(svg.hasSuffix("</svg>\n"))
    }

    @Test("投影位置：原點在畫面中央，對稱的線左右對稱")
    func projection() throws {
        let svg = SVGExport.render(stage(line([-1, 0, 0], [1, 0, 0])), camera: frontCamera())
        let path = try #require(paths(svg).first)
        let p    = points(path)

        #expect(p.count == 2)
        #expect(p.allSatisfy { $0.y == 540 })              // y = 0 → 畫面垂直中央
        #expect(p[0].x + p[1].x == 1920)                    // 對稱於水平中央
        #expect(abs(p[0].x - p[1].x) == 200)                // focal 1000 × 1 / 距離 10 = 100，兩邊各 100
    }

    @Test("上面的點在 SVG 裡 y 比較小（SVG 的 y 朝下）")
    func yPointsDown() throws {
        let svg = SVGExport.render(stage(line([0, 0, 0], [0, 1, 0])), camera: frontCamera())
        let p   = points(try #require(paths(svg).first))
        #expect(p[0].y == 540)
        #expect(p[1].y == 440)
    }

    @Test("只輸出使用者的 line／curve：grid、axis、隱藏的、相機都不輸出")
    func onlyUserShapes() {
        let objects : [any StageObject] =
            line([0, 0, 0], [1, 0, 0])
            + line([0, 0, 0], [0, 1, 0], hidden: true)
            + [GridShape(), AxisShape(), frontCamera()]
        let svg = SVGExport.render(stage(objects), camera: frontCamera())
        #expect(paths(svg).count == 1)
    }

    @Test("在相機後面的線不輸出")
    func behindCameraSkipped() {
        let svg = SVGExport.render(stage(line([0, 0, 0], [0, 0, 20])), camera: frontCamera())   // z = 20 在相機後面
        #expect(paths(svg).isEmpty)
    }

    @Test("曲線輸出成折線：點數 = curveSample + 1，兩端在錨點上")
    func curveAsPolyline() throws {
        let p0 = AnchorObject([-1, 0, 0]), p3 = AnchorObject([1, 0, 0])
        let h0 = AnchorObject([-1, 1, 0]), h3 = AnchorObject([1, 1, 0])
        let c0 = CurveAnchorObject(current: p0.id.idh(AnchorObject.self), back: nil, forth: h0.id.idh(AnchorObject.self))
        let c3 = CurveAnchorObject(current: p3.id.idh(AnchorObject.self), back: h3.id.idh(AnchorObject.self), forth: nil)
        var style = CArtStyle()
        style.curveSample = 10
        let curve = ShapeCurve(anchorA: c0.id.idh(CurveAnchorObject.self),
                               anchorB: c3.id.idh(CurveAnchorObject.self), style: style)

        let svg = SVGExport.render(stage([p0, p3, h0, h3, c0, c3, curve]), camera: frontCamera())
        let p   = points(try #require(paths(svg).first))
        #expect(p.count == 11)
        #expect(p.first!.x == 860 && p.first!.y == 540)
        #expect(p.last!.x  == 1060 && p.last!.y  == 540)
        #expect(p[5].y < 540)                               // 中間被往上拉（控制點在 y = 1）
    }

    @Test("樣式：stroke 顏色、粗細、透明度；fill 沒設 = none")
    func styleAttributes() throws {
        let red  = CArtStyle(HueCrown.red, nil, 2.5)
        let half = CArtStyle(CColor(raw: [0, 0, 1, 0.5]), CColor(raw: [0, 1, 0, 0.25]), 1)
        let svg  = SVGExport.render(stage(line([0, 0, 0], [1, 0, 0], style: red)
                                          + line([0, 0, 0], [0, 1, 0], style: half)), camera: frontCamera())
        let ps = paths(svg)
        try #require(ps.count == 2)

        #expect(attr(ps[0], "stroke") == "#ff0000")
        #expect(attr(ps[0], "stroke-width") == "2.5")
        #expect(attr(ps[0], "fill") == "none")
        #expect(attr(ps[0], "stroke-opacity") == nil)

        #expect(attr(ps[1], "stroke") == "#0000ff")
        #expect(attr(ps[1], "stroke-opacity") == "0.5")
        #expect(attr(ps[1], "fill") == "#00ff00")
        #expect(attr(ps[1], "fill-opacity") == "0.25")
    }
}
