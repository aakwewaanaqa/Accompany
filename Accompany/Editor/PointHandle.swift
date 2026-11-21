//
//  PointHandle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

import SwiftUI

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
    
    func drag(_ start: Vec3, from: CGPoint, to: CGPoint, _ camera: Camera) -> Vec3 {
        let plane = Plane(origin: start, normal: camera.forward.raw)   // 平行螢幕、穿過起點
        guard let a = camera.ray(from).intersect(plane),
              let b = camera.ray(to).intersect(plane)
        else { return start }
        return start + (b - a)
    }
}
