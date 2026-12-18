//
//  OrbitTargetTests.swift
//  AccompanyTests
//
//  平移時 orbit 目標跟著走；拉近拉遠不帶；重新選取就回到選取中心
//

import Testing
import simd
import Foundation
@testable import Accompany

@MainActor
@Suite("orbit 目標跟著平移")
struct OrbitTargetTests {
    func near(_ a: CVec3<Space.World>?, _ b: Vec3) -> Bool { a.map { simd_length($0.raw - b) < 1e-9 } ?? false }

    @Test("平移：目標跟著移同樣的量")
    func panMovesTarget() {
        let r = Router()
        r.panCamera([3, 1, 0].cv3())
        r.panCamera([1, 0, 2].cv3())
        #expect(near(r.camTarget, [4, 1, 2]))
    }

    @Test("重新選取：回到選取中心；取消再選回同一批也算重新選取")
    func reselectResets() {
        let r  = Router()
        let id = UUID()
        r.layerTool.selectionIds = [id]
        r.panCamera([5, 0, 0].cv3())
        #expect(near(r.camTarget, [5, 0, 0]))

        r.layerTool.selectionIds = []
        r.layerTool.selectionIds = [id]
        #expect(near(r.camTarget, [0, 0, 0]))

        r.panCamera([0, 2, 0].cv3())          // 重新選取後再平移：從 0 開始累積
        #expect(near(r.camTarget, [0, 2, 0]))
    }

    @Test("指定一樣的選取（沒變）：偏移還在")
    func sameSelectionKeeps() {
        let r  = Router()
        let id = UUID()
        r.layerTool.selectionIds = [id]
        r.panCamera([5, 0, 0].cv3())
        r.layerTool.selectionIds = [id]
        #expect(near(r.camTarget, [5, 0, 0]))
    }

    @Test("捏合（拉近拉遠）：目標不動")
    func pinchKeepsTarget() {
        let r = Router()
        r.canvasTool.camera.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        r.cameraPinch(2)
        #expect(near(r.camTarget, [0, 0, 0]))
        #expect(r.canvasTool.camera.pos.raw.z < 10)
    }

    @Test("原地轉頭：目標跟著視線轉，在相機座標裡位置不變、距離不變")
    func lookCarriesTarget() throws {
        let r = Router()
        r.canvasTool.camera.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        let target = try #require(r.camTarget)
        r.lookCamera(yaw: Degree(degree: 30), pitch: Degree(degree: 10), target: target)

        let cam = r.canvasTool.camera
        let t   = try #require(r.camTarget).raw
        #expect(abs(simd_length(t - cam.pos.raw) - 10) < 1e-9)                // 距離不變
        #expect(simd_length(simd_normalize(t - cam.pos.raw) - cam.forward.raw) < 1e-9)   // 還在正前方
    }

    @Test("f（正對選取）：平移過的目標回到選取中心")
    func faceResetsTarget() {
        let ws = Workspace()
        let r  = ws.router
        // 三個點的重心在原點（測試裡沒有渲染，選取中心會退回原點；重點是偏移有沒有被丟掉）
        let objs = Primitives.segment([-1, -1, 0].cv3(), [1, -1, 0].cv3()) + Primitives.segment([0, 2, 0].cv3(), [0, 2, 1].cv3())
        ws.repo.mutate { $0.objects += objs }
        let anchors = objs.compactMap { $0 as? AnchorObject }
        r.anchorTool.selectionIds = Set(anchors.prefix(3).map(\.id))
        r.canvasTool.camera.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))

        ws.run { r.panCamera([5, 0, 0].cv3()) }
        #expect(near(r.camTarget, [5, 0, 0]))
        ws.run { r.faceSelection() }
        #expect(near(r.camTarget, [0, 0, 0]))
    }
}
