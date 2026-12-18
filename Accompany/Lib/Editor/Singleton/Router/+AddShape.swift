//
//  Router+AddShape.swift
//  Accompany
//

import Foundation
import simd

/// ＋ 選單能加的物件
enum NewShape : String, CaseIterable {
    case line, curve, circle, camera

    var label : String { rawValue.capitalized }
}

extension Router {
    /// ＋ 選單：在目前焦點、正對編輯相機的平面上加一個新物件，大小跟相機距離成比例（畫面上看起來差不多大）。
    /// 加完選取它（camera 除外：選了也沒有點可以編）。一次 mutate = 一步 undo
    func addShape(_ kind: NewShape) {
        let view = canvasTool.camera
        guard kind != .camera else {
            let count = repo.getStage().objects.filter { $0 is CameraObject }.count
            repo.mutate { $0.objects.append(CameraObject(name: "camera \(count + 1)", from: view)) }
            return
        }

        let center = camTarget ?? [0, 0, 0].cv3()     // camTarget 會讀 Repo，先在 mutate 外算好
        let dist   = max(simd_length(view.pos.raw - center.raw), 1)
        let frame  = Primitives.Frame(center: center, right: view.right, up: view.up, size: dist * 0.15)

        let objs : [any StageObject] = switch kind {
        case .line:   Primitives.line(frame)
        case .curve:  Primitives.curve(frame)
        case .circle: Primitives.circle(frame)
        case .camera: []
        }
        repo.mutate { $0.objects.append(contentsOf: objs) }

        if let shape = objs.last { layerTool.selectionIds = [shape.id] }
        anchorTool.selectionIds = []
    }
}
