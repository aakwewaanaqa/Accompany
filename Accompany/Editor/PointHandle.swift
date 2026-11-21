//
//  PointHandle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import SwiftUI
import simd

// 一個點：菱形，拖的時候平行螢幕移動（Unity 的 Handles.FreeMoveHandle）。
struct PointHandle : Handle3 {
    typealias Value = Vec3
    
    func draw(_ ctx: GraphicsContext, _ camera: Camera, _ value: Vec3, selected: Bool) {
        guard let p = camera.project(camera.toView(value.c3(Space.World.self)))
              else { return }
        
        var ctx = ctx
        ctx.translateBy(x: p.x, y: p.y)

        var gizmoPath = Path()
        gizmoPath.move(to: CGPoint(x: -5, y: 0))
        gizmoPath.addLine(to: CGPoint(x: 0, y: 5))
        gizmoPath.addLine(to: CGPoint(x: 5, y: 0))
        gizmoPath.addLine(to: CGPoint(x: 0, y: -5))
        gizmoPath.closeSubpath()

        // 寬到窄疊三圈，最後填滿蓋掉內半邊；選到的填橘色（Blender 的選取色）。
        ctx.stroke(gizmoPath, with: .color(Color.black), lineWidth: 6)
        ctx.stroke(gizmoPath, with: .color(Color.white), lineWidth: 4)
        ctx.stroke(gizmoPath, with: .color(Color.black), lineWidth: 2)
        ctx.fill(gizmoPath,   with: .color(selected ? Color.accentColor : Color.white))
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
