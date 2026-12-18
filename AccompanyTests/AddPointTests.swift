//
//  AddPointTests.swift
//  AccompanyTests
//
//  a 鍵加點：位置在「穿過焦點、正對相機」的平面上；選了 path 就接上去，沒選就新建
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("加點（a）")
struct AddPointTests {

    /// 相機在 (0, 0, 10) 看向原點、畫布 1920×1080、焦點在原點 → 平面就是 z = 0
    func workspace() -> Workspace {
        let ws = Workspace()
        var cam   = Camera()
        cam.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        cam.focal = 1000
        ws.router.canvasTool.rc = RenderContext(camera: cam, size: CVec2(raw: [1920, 1080]), focus: [0, 0, 0].cv3())
        return ws
    }

    func paths(_ ws: Workspace) -> [ShapePath] {
        ws.repo.getStage().objects.compactMap { $0 as? ShapePath }
    }

    /// path 上每個點的 World 位置
    func positions(_ ws: Workspace, _ path: ShapePath) -> [CVec3<Space.World>] {
        ws.run { path.points.compactMap { $0.get()?.current.get()?.pos } }
    }

    func near(_ a: CVec3<Space.World>, _ b: Vec3) -> Bool { (a.raw - b).length < 1e-9 }

    @Test("沒選東西：新建一條 path，點在游標位置，選取 path 和新點")
    func createsPath() throws {
        let ws = workspace()
        ws.run { ws.router.addPoint(at: CVec2(raw: [960, 540])) }   // 畫面中央 → 原點

        let path = try #require(paths(ws).first)
        #expect(paths(ws).count == 1)
        #expect(near(try #require(positions(ws, path).first), [0, 0, 0]))
        #expect(ws.router.layerTool.selectionIds == [path.id])
        let anchorId = ws.run { path.points.first?.get()?.current.id }
        #expect(ws.router.anchorTool.selectionIds == Set([anchorId].compactMap { $0 }))
    }

    @Test("加完點：選取換成最新的點（不累加）")
    func selectsNewestPoint() throws {
        let ws = workspace()
        ws.run {
            ws.router.addPoint(at: CVec2(raw: [960, 540]))
            ws.router.addPoint(at: CVec2(raw: [1060, 540]))
        }
        let path = try #require(paths(ws).first)
        let last = ws.run { path.points.last?.get()?.current.id }
        #expect(ws.router.anchorTool.selectionIds == Set([last].compactMap { $0 }))
    }

    @Test("z：切換選取 path 的封閉；沒選 path 就不動")
    func toggleClosed() throws {
        let ws = workspace()
        ws.run { ws.router.toggleClosed() }                          // 沒選 → 什麼都不做
        #expect(ws.repo.revision == 0)

        ws.run {
            ws.router.addPoint(at: CVec2(raw: [960, 540]))
            ws.router.addPoint(at: CVec2(raw: [1060, 540]))
            ws.router.toggleClosed()
        }
        #expect(try #require(paths(ws).first).closed)
        ws.run { ws.router.toggleClosed() }
        #expect(try #require(paths(ws).first).closed == false)
    }

    @Test("選了 path：接在尾端，不會新建")
    func appendsToSelectedPath() throws {
        let ws = workspace()
        ws.run {
            ws.router.addPoint(at: CVec2(raw: [960, 540]))
            ws.router.addPoint(at: CVec2(raw: [1060, 540]))          // 往右 100px → x = 100 × 10 / 1000 = 1
            ws.router.addPoint(at: CVec2(raw: [1060, 440]))          // 再往上 100px → y = 1
        }
        let path = try #require(paths(ws).first)
        #expect(paths(ws).count == 1)

        let ps = positions(ws, path)
        try #require(ps.count == 3)
        #expect(near(ps[0], [0, 0, 0]))
        #expect(near(ps[1], [1, 0, 0]))
        #expect(near(ps[2], [1, 1, 0]))
    }

    @Test("選的不是 path（是 line）：新建一條，不會改到那條 line")
    func otherShapeSelectedCreatesNew() throws {
        let ws = workspace()
        let a = AnchorObject([0, 0, 0]), b = AnchorObject([1, 0, 0])
        let line = ShapeLine(anchorA: a.idh, anchorB: b.idh)
        ws.repo.mutate { $0.objects += [a, b, line] as [any StageObject] }
        ws.router.layerTool.selectionIds = [line.id]

        ws.run { ws.router.addPoint(at: CVec2(raw: [960, 540])) }

        let path = try #require(paths(ws).first)
        #expect(ws.router.layerTool.selectionIds == [path.id])
        #expect(ws.repo.getStage().objects.contains { $0.id == line.id })
    }

    @Test("焦點不在原點：新點跟焦點同深度")
    func depthFollowsFocus() throws {
        let ws = workspace()
        ws.router.canvasTool.rc.focus = [0, 0, -5].cv3()            // 平面變成 z = -5
        ws.run { ws.router.addPoint(at: CVec2(raw: [1060, 540])) }   // 距離 15 → x = 100 × 15 / 1000 = 1.5

        let p = try #require(paths(ws).first.flatMap { positions(ws, $0).first })
        #expect(near(p, [1.5, 0, -5]))
    }

    @Test("加一個點 = 一次 mutate（文件只標髒一次）")
    func oneMutatePerPoint() {
        let ws = workspace()
        ws.run { ws.router.addPoint(at: CVec2(raw: [960, 540])) }
        #expect(ws.repo.revision == 1)
    }

    @Test("焦點不在畫面中央：新點仍在「垂直於視線」的平面上（透視下也不會翹出去）")
    func planeIsPerpendicularToView() throws {
        let ws = workspace()
        ws.router.canvasTool.rc.focus = [3, 2, 0].cv3()             // 偏離視線軸；平面仍是 z = 0
        ws.run { ws.router.addPoint(at: CVec2(raw: [1400, 200])) }   // 畫面右上角
        let p = try #require(paths(ws).first.flatMap { positions(ws, $0).first })
        #expect(abs(p.z) < 1e-9)
    }

    @Test("選了鎖滿的 path（線段）：不接上去，新建一條")
    func fullPathStartsNew() throws {
        let ws = workspace()
        let a = AnchorObject([0, 0, 0]), b = AnchorObject([1, 0, 0])
        let ca = CurveAnchorObject(current: a.idh), cb = CurveAnchorObject(current: b.idh)
        let segment = ShapePath(points: [ca.idh, cb.idh], pointLimit: 2)
        ws.repo.mutate { $0.objects += [a, b, ca, cb, segment] as [any StageObject] }
        ws.router.layerTool.selectionIds = [segment.id]

        ws.run { ws.router.addPoint(at: CVec2(raw: [960, 540])) }

        #expect(paths(ws).count == 2)
        let kept = try #require(paths(ws).first { $0.id == segment.id })
        #expect(kept.points.count == 2)
        #expect(ws.router.layerTool.selectionIds != [segment.id])     // 選取換成新的那條
    }
}
