//
//  Viewport.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

import SwiftUI

// 3D 場景的畫面，像 Unity 的 Camera 在 render：物件只交出 World 坐標的線段，投影和繪製都在這裡。
struct Viewport : View {
    var camera: Camera
    var objects: [any SceneObject] = []
    var background = Color(hex: 0x9ED06D)

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(background))
            ctx.translateBy(x: size.width / 2, y: size.height / 2)

            for object in objects {
                for line in object.lines {
                    draw(line, in: ctx)
                }
            }
        }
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
