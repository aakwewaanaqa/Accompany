//
//  Viewport.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import SwiftUI
import simd

// 3D 場景的畫面，像 Unity 的 Camera 在 render：物件交出 Model 坐標的面，乘上 Node 的矩陣變成 World，投影和繪製都在這裡。
struct Viewport : View {
    var camera: Camera
    var nodes: [Node] = []
    @Binding var selection: Node.ID?
    var grid = GroundGrid()
    var background = Color(hex: 0x9ED06D)   // 地面顏色
    var skyTop     = Color(hex: 0x5B9BD5)
    var skyHorizon = Color(hex: 0xDCEBF5)

    var body: some View {
        Canvas { ctx, size in
            drawSky(in: ctx, size: size)
            ctx.translateBy(x: size.width / 2, y: size.height / 2)

            for line in grid.lines {
                draw(line, in: ctx)
            }
            // 每個物體看得到的面合成一個 path：一次填色、一次描邊，輸出 SVG 也是一個 <path>。
            for shape in shapes() {
                let picked = shape.id == selection
                ctx.fill(shape.path, with: .color(shape.color))
                ctx.stroke(shape.path, with: .color(picked ? .accentColor : shape.stroke),
                           style: StrokeStyle(lineWidth: picked ? shape.strokeWidth + 1.5 : shape.strokeWidth, lineJoin: .round))
            }
        }
        // 點擊選取：從最近的物體往遠找，點在誰的剪影裡就是誰；點到空白就取消（回到 Scene）。
        .gesture(SpatialTapGesture().onEnded { tap in
            let p = CGPoint(x: tap.location.x - size.width / 2, y: tap.location.y - size.height / 2)
            selection = shapes().reversed().first { $0.path.contains(p) }?.id
        })
        .onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
    }

    @State private var size = CGSize.zero

    // 物體之間從遠畫到近（畫家演算法）。
    private func shapes() -> [Shape] {
        nodes.flatMap { $0.flatten() }
            .compactMap { item in
                item.node.shape.flatMap { silhouette($0.faces.map { $0.toWorld(item.world) }) }
                    .map { var s = $0; s.id = item.node.id; return s }
            }
            .sorted { $0.depth > $1.depth }
    }

    // 地平線 = 無限遠的水平方向投影到螢幕的位置。沒有 roll，所以是一條水平線，
    // 高度只跟 pitch 有關：y = focal · tan(pitch)（抬頭時地平線往下掉）。
    private func drawSky(in ctx: GraphicsContext, size: CGSize) {
        let horizon = size.height / 2 + camera.focal * camera.pitch.fTan()
        let top = CGPoint(x: 0, y: horizon - size.height)   // 漸層長度固定一個畫面高，抬頭低頭時顏色跟著走
        let mid = CGPoint(x: 0, y: horizon)
        let bottom = CGPoint(x: 0, y: horizon + size.height)
        let skyRect = CGRect(x: 0, y: 0, width: size.width, height: max(0, min(size.height, horizon)))
        let groundRect = CGRect(x: 0, y: skyRect.maxY, width: size.width, height: size.height - skyRect.maxY)

        ctx.fill(Path(skyRect), with: .linearGradient(
            Gradient(colors: [skyTop, skyHorizon]), startPoint: top, endPoint: mid))
        // 地面靠近地平線時混一點天空色，像遠方的霧氣。
        ctx.fill(Path(groundRect), with: .linearGradient(
            Gradient(colors: [background.mix(with: skyHorizon, by: 0.5), background]), startPoint: mid, endPoint: bottom))
    }

    // 先在 View space 裁到 near plane，再投影。只裁 near：左右上下 Canvas 自己會裁，遠的也不會出錯。
    private func draw(_ line: LineSegment, in ctx: GraphicsContext) {
        guard let (va, vb) = clipNear(camera.toView(line.a), camera.toView(line.b)),
              let a = camera.project(va),
              let b = camera.project(vb)
        else { return }
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        ctx.stroke(path, with: .color(line.color), lineWidth: line.width)
    }

    // 法線背對相機就是背面，跟 Unity 的 Cull Back 一樣。
    private func isFront(_ face: Face<Space.World>) -> Bool {
        face.normal.dot((face.center - camera.pos).raw) < 0
    }

    private struct Shape {
        var id: Node.ID?
        var path: Path
        var depth: Double
        var color: Color, stroke: Color, strokeWidth: Double
    }

    // 看得到的面的聯集 = 只被一個看得到的面用到的邊，串成一圈就是外框。
    // 沿用那個面的繞行方向（a → b），每個點剛好接到下一條邊，一路走回起點。
    private func silhouette(_ faces: [Face<Space.World>]) -> Shape? {
        let front = faces.map(isFront)
        guard let first = front.firstIndex(of: true) else { return nil }

        var owners: [Edge: [Int]] = [:]
        var directed: [(Vec3, Vec3)] = []
        for (f, face) in faces.enumerated() where front[f] {
            for (i, a) in face.points.enumerated() {
                let b = face.points[(i + 1) % face.points.count]
                owners[Edge(a.raw, b.raw), default: []].append(f)
                directed.append((a.raw, b.raw))
            }
        }

        var next: [Vec3: Vec3] = [:]
        for (a, b) in directed where owners[Edge(a, b)]!.count == 1 {
            next[a] = b
        }

        // 可能不只一圈（例如中空的東西），每圈都是一個 subpath。
        var path = Path()
        var depths: [Double] = []
        while let start = next.keys.first {
            var loop: [CVec3<Space.World>] = []
            var p = start
            while let q = next.removeValue(forKey: p) {
                loop.append(p.toCVec3())
                p = q
            }
            let view = clipNear(loop.map(camera.toView))
            let screen = view.compactMap(camera.project)
            guard screen.count >= 3, screen.count == view.count else { continue }
            path.addLines(screen)
            path.closeSubpath()
            depths += view.map { -$0.z }
        }
        guard !depths.isEmpty else { return nil }

        let style = faces[first]
        return Shape(path: path, depth: depths.reduce(0, +) / Double(depths.count),
                     color: style.color, stroke: style.stroke, strokeWidth: style.strokeWidth)
    }

    // Sutherland–Hodgman，只對 near 一個平面：沿著邊走，留下前面的點，跨過時補上交點。
    private func clipNear(_ poly: [CVec3<Space.View>]) -> [CVec3<Space.View>] {
        let near = camera.near
        var result: [CVec3<Space.View>] = []
        for (i, a) in poly.enumerated() {
            let b = poly[(i + 1) % poly.count]
            let da = -a.z, db = -b.z
            if da >= near { result.append(a) }
            if (da >= near) != (db >= near) {
                result.append(a + (b - a) * ((near - da) / (db - da)))
            }
        }
        return result
    }

    // 兩端都在 near 前面：原樣；都在後面：nil；跨過：把後面那端換成交點 a + (b − a)·t。
    private func clipNear(_ a: CVec3<Space.View>, _ b: CVec3<Space.View>) -> (CVec3<Space.View>, CVec3<Space.View>)? {
        let near = camera.near
        let da = -a.z, db = -b.z
        if da >= near && db >= near { return (a, b) }
        if da < near && db < near { return nil }
        let t = (near - da) / (db - da)
        let hit = a + (b - a) * t
        return da < near ? (hit, b) : (a, hit)
    }
}

// 不分方向的邊：(a, b) 和 (b, a) 算同一條，拿來找兩個面共用的邊。
private struct Edge: Hashable {
    let a: Vec3, b: Vec3
    init(_ p: Vec3, _ q: Vec3) {
        (a, b) = (p.x, p.y, p.z) < (q.x, q.y, q.z) ? (p, q) : (q, p)
    }
}
