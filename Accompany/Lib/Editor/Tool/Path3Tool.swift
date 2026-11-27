//
//  HandleTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

@MainActor
@Observable
final class Path3Tool : Tool,
                        NodeSelection.Receiver,
                        CameraMovement.Receiver
{
    var activated        : Bool      = false
    var cam              : Camera?   = nil
    var node             : Node?     = nil
    var obj              : Path3Obj? { node?.shape as? Path3Obj }
    
    struct AnchorData {
        var anchor   : Anchor
        var origin   : CVec2<Space.Canvas>
        var inPoint  : CVec2<Space.Canvas>?
        var outPoint : CVec2<Space.Canvas>?
    }
    
    private func getData(_ size: CGSize) -> [AnchorData] {
        guard
            activated == true,
            let cam = self.cam,
            let node = self.node,
            let obj = self.obj
        else { return [] }
        
        let project : (Vec3?) -> CVec2<Space.Canvas>? = { v in
            guard
                let step1 = v?.c3(Space.Model.self),
                case let step2 = node.world.transformPoint(step1),
                case let step3 = cam.toView(step2),
                let step4 = cam.toProjection(step3),
                case let step5 = step4.toCanvas(size) else { return nil }
            return step5
        }
        
        return obj.paths.flatMap(\.contours).flatMap(\.anchors).compactMap({ a in
            guard let originPoint = project(a.origin) else { return nil }
            
            let inPoint  = project(a.inPoint)
            let outPoint = project(a.outPoint)

            return AnchorData(
                anchor: a,
                origin: originPoint,
                inPoint: inPoint,
                outPoint: outPoint
            )
        })
    }
    
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        guard activated else { return false }
        return false
    }
    
    func on(_ signal: CameraMovement) {
        cam = signal.cam
    }
    
    func on(_ signal: NodeSelection) {
        guard signal.selection.count == 1 else { return }
//        node = signal.selection.first
    }
    
    struct Overlay : View {
        let tool : Path3Tool = Router.s.path3
        
        private func drawDiamond(_ pos: CGPoint, _ p: inout Path) -> Void {
            p.move(to: pos + CGPoint(x: 0, y: 5))
            p.addLine(to: pos + CGPoint(x: 5, y: 0))
            p.addLine(to: pos + CGPoint(x: 0, y: -5))
            p.addLine(to: pos + CGPoint(x: -5, y: 0))
            p.closeSubpath()
        }
        
        var body: some View {
            Canvas { ctx, size in
                tool.getData(size).forEach({ data in
                    let cg = data.origin.toCG()
                    ctx.stroke(Path { p in drawDiamond(cg, &p) }, with: .color(.black))
                    
                    if let cg = data.inPoint?.toCG() {
                        ctx.stroke(Path { p in drawDiamond(cg, &p) }, with: .color(.black))
                    }
                    if let cg = data.outPoint?.toCG() {
                        ctx.stroke(Path { p in drawDiamond(cg, &p) }, with: .color(.black))
                    }
                })
            }
            .allowsHitTesting(false)
        }
    }
}
