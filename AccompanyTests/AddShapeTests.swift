//
//  AddShapeTests.swift
//  AccompanyTests
//
//  ＋ 選單：新物件放在焦點、正對相機，加完選取它，一次一步 undo
//

import Testing
import Foundation
import simd
@testable import Accompany

@MainActor
@Suite("＋ 選單加物件")
struct AddShapeTests {

    /// 編輯相機在 (0, 0, 10) 看向原點 → 焦點（沒選東西 = 原點）的正對平面是 z = 0
    func workspace() -> Workspace {
        let ws = Workspace()
        ws.router.canvasTool.camera.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        return ws
    }

    func points(_ ws: Workspace, _ path: ShapePath) -> [Vec3] {
        ws.run { path.points.compactMap { $0.get()?.current.get()?.pos.raw } }
    }

    @Test("Line／Curve／Circle：各加一個 path，點都在 z = 0 平面上，選取新 path", arguments: [NewShape.line, .curve, .circle])
    func addsOnPlane(_ kind: NewShape) throws {
        let ws = workspace()
        ws.run { ws.router.addShape(kind) }

        let paths = ws.repo.getStage().objects.compactMap { $0 as? ShapePath }
        #expect(paths.count == 1)
        let path = try #require(paths.first)
        #expect(ws.router.layerTool.selectionIds == [path.id])
        #expect(ws.router.anchorTool.selectionIds.isEmpty)

        let ps = points(ws, path)
        #expect(ps.count == (kind == .circle ? 4 : 2))
        #expect(ps.allSatisfy { abs($0.z) < 1e-9 })
        #expect(path.closed == (kind == .circle))
        #expect(path.pointLimit == (kind == .circle ? nil : 2))
    }

    @Test("Circle：4 點離中心等距，每點兩根柄共線")
    func circleShape() throws {
        let ws = workspace()
        ws.run { ws.router.addShape(.circle) }
        let path  = try #require(ws.repo.getStage().objects.compactMap { $0 as? ShapePath }.first)
        let radii = points(ws, path).map { simd_length($0) }
        #expect(radii.allSatisfy { abs($0 - radii[0]) < 1e-9 && $0 > 0 })

        let collinear = ws.run {
            path.points.allSatisfy { h in
                guard let ca = h.get(), let p = ca.current.get()?.pos.raw,
                      let b = ca.back?.get()?.pos.raw, let f = ca.forth?.get()?.pos.raw else { return false }
                return simd_length(simd_cross(b - p, f - p)) < 1e-9
            }
        }
        #expect(collinear)
    }

    @Test("Camera：加一台相機，不改選取")
    func addsCamera() {
        let ws = workspace()
        ws.run { ws.router.addShape(.camera) }
        #expect(ws.repo.getStage().objects.filter { $0 is CameraObject }.count == 1)
        #expect(ws.router.layerTool.selectionIds.isEmpty)
    }

    @Test("一次加物件 = 一步 undo")
    func oneUndoStep() {
        let ws = workspace()
        let before = ws.repo.getStage().objects.count
        ws.run { ws.router.addShape(.circle) }
        ws.repo.undo()
        #expect(ws.repo.getStage().objects.count == before)
    }
}
