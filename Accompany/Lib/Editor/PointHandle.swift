//
//  PointHandle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import SwiftUI
import simd

// 一個點，拖的時候平行螢幕移動（Unity 的 Handles.FreeMoveHandle）。
//   沒有方向  菱形
//   有方向    指向那裡的三角形，填色半透明：好幾個疊在一起時看得到每一個的外框、各指各的方向，
//             數得出有幾個，也認得出哪個是哪條線的。
struct PointHandle : Handle3 {
    typealias Value = Vec3
    
    func draw(_ ctx: GraphicsContext, _ camera: Camera, _ value: Vec3, selected: Bool, facing: Vec3?) {
        guard let p = screen(value, camera) else { return }

        var ctx = ctx
        ctx.translateBy(x: p.x, y: p.y)

        var gizmoPath = Path()
        let angle = angle(value, facing, camera)
        if let angle {
            ctx.rotate(by: .radians(angle))
            gizmoPath.move(to: CGPoint(x: 10, y: 0))
            gizmoPath.addLine(to: CGPoint(x: -6, y: 7))
            gizmoPath.addLine(to: CGPoint(x: -6, y: -7))
        } else {
            gizmoPath.move(to: CGPoint(x: -5, y: 0))
            gizmoPath.addLine(to: CGPoint(x: 0, y: 5))
            gizmoPath.addLine(to: CGPoint(x: 5, y: 0))
            gizmoPath.addLine(to: CGPoint(x: 0, y: -5))
        }
        gizmoPath.closeSubpath()

        // 選到的填橘色（Blender 的選取色）。
        let fill = selected ? Color.accentColor : Color.white
        if angle != nil {
            // 三角形：只留一圈細黑邊，面積都給填色；填半透明，疊在下面的那幾個透得出來。
            ctx.fill(gizmoPath, with: .color(fill.opacity(selected ? 0.85 : 0.5)))
            ctx.stroke(gizmoPath, with: .color(Color.black), lineWidth: 1)
        } else {
            // 菱形：寬到窄疊三圈，最後填滿蓋掉內半邊。
            ctx.stroke(gizmoPath, with: .color(Color.black), lineWidth: 6)
            ctx.stroke(gizmoPath, with: .color(Color.white), lineWidth: 4)
            ctx.stroke(gizmoPath, with: .color(Color.black), lineWidth: 2)
            ctx.fill(gizmoPath, with: .color(fill))
        }
    }

    private func screen(_ p: Vec3, _ camera: Camera) -> CGPoint? {
        camera.project(camera.toView(p.c3(Space.World.self)))
    }

    // facing 投影到螢幕上的角度。往前跨一小步再投影，跨多遠看離相機多遠，免得近大遠小差太多。
    // 正對相機（螢幕上縮成一點）就算不出來，退回菱形。
    private func angle(_ value: Vec3, _ facing: Vec3?, _ camera: Camera) -> Double? {
        guard let facing, let p = screen(value, camera) else { return nil }
        let depth = max(-camera.toView(value.c3(Space.World.self)).z, 1e-3)
        guard let q = screen(value + simd_normalize(facing) * depth * 0.05, camera) else { return nil }
        let d = CGPoint(x: q.x - p.x, y: q.y - p.y)
        guard hypot(d.x, d.y) > 0.5 else { return nil }
        return atan2(d.y, d.x)
    }
    
    func distance(_ mouse: CGPoint, _ camera: Camera, _ value: Vec3) -> Double {
        guard let p = camera.project(camera.toView(value.c3(Space.World.self)))
              else { return .infinity }        // 在相機後面 = 永遠點不到

        return hypot(mouse.x - p.x, mouse.y - p.y)
    }
    
    // 鎖軸的方式跟 ModalTransform 一樣，只是軸直接用 World 的（點本來就是 World 位置）。
    //   自由：平面面向相機（Unity 的 FreeMoveHandle）
    //   排除 i 軸：平面的法線就是 i 軸
    //   鎖 i 軸：挑一個包含 i 軸、又最面向相機的平面，打到之後只留 i 軸的分量
    func drag(_ start: Vec3, from: CGPoint, to: CGPoint, _ camera: Camera, _ constraint: AxisConstraint) -> Vec3? {
        let forward = camera.forward.raw
        let normal: Vec3
        switch constraint {
        case .free:
            normal = forward
        case .plane(let i):
            normal = .axis(i)
        case .axis(let i):
            let a = Vec3.axis(i)
            let n = forward - a * forward.dot(a)              // forward 去掉沿著軸的部分
            guard simd_length(n) > 1e-6 else { return nil }   // 軸正對著相機，拉不動
            normal = n
        }
        let plane = Plane(origin: start, normal: normal)      // 穿過起點
        guard let a = camera.ray(from).intersect(plane),
              let b = camera.ray(to).intersect(plane)
        else { return nil }
        var d = b - a
        switch constraint {
        case .free: break
        case .plane(let i): d[i] = 0
        case .axis(let i): d = .axis(i) * d[i]
        }
        return start + d
    }
}
