//
//  HandleTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import SwiftUI

@Observable
final class Path3Tool : Tool, Reciever<ObjectSelection<Node>> {
    var activated : Bool = false
    var node      : Node? = nil
    
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        guard activated else { return false }
        return false
    }
    
    func on(_ signal: ObjectSelection<Node>) {
        guard
            signal.selection.count == 1,
            let solo = signal.selection.first
        else {
            node = nil
            return
        }
        
        node = solo
        
        return
    }
    
    struct Overlay : View {
        @State var tool : Path3Tool = Router.s.path3
        var cam         : Camera
        
        var body: some View {
            if let node = tool.node, let obj = node.shape as? Path3Obj {
                Canvas { ctx, size in
                    ctx.translateBy(x: size.width / 2, y: size.height / 2)
                    for p in obj.paths {
                        for c in p.contours {
                            for a in c.anchors {
                                if let handlePos = Space.Model.self
                                    |> a.origin.c3
                                    |> node.world.transformPoint
                                    |> cam.toView
                                    |> cam.project
                                {
                                    let p = Path { p in
                                        p.move(to: handlePos + CGPoint(x: 0, y: 5))
                                        p.addLine(to: handlePos + CGPoint(x: 5, y: 0))
                                        p.addLine(to: handlePos + CGPoint(x: 0, y: -5))
                                        p.addLine(to: handlePos + CGPoint(x: -5, y: 0))
                                        p.closeSubpath()
                                    }
                                    
                                    ctx.stroke(p, with: .color(.white))
                                }
                            }
                        }
                    }
                }.allowsHitTesting(false)
            }
        }
    }
}
