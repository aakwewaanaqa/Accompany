//
//  DeleteTests.swift
//  AccompanyTests
//
//  ⌫：刪點、刪物件。只清掉沒有其他 shape 在用的點
//

import Testing
import SwiftUI
@testable import Accompany

@MainActor
@Suite("刪除")
struct DeleteTests {

    /// 4 點 path，第 1 點（index 1）有兩根柄
    struct Fixture {
        var stage   : Stage
        let path    : ShapePath
        let anchors : [AnchorObject]
        let cas     : [CurveAnchorObject]
        let back    : AnchorObject
        let forth   : AnchorObject
    }

    func fixture() -> Fixture {
        let anchors = [Vec3(0, 0, 0), [1, 0, 0], [2, 0, 0], [3, 0, 0]].map { AnchorObject($0) }
        let back = AnchorObject([0.5, 1, 0]), forth = AnchorObject([1.5, 1, 0])
        var cas = anchors.map { CurveAnchorObject(current: $0.idh) }
        cas[1].back = back.idh; cas[1].forth = forth.idh
        let path = ShapePath(points: cas.map(\.idh))
        var stage = Stage()
        stage.objects = anchors as [any StageObject] + [back, forth] + cas + [path]
        return Fixture(stage: stage, path: path, anchors: anchors, cas: cas, back: back, forth: forth)
    }

    func has(_ s: Stage, _ id: UUID) -> Bool { s.objects.contains { $0.id == id } }
    func path(_ s: Stage, _ id: UUID) -> ShapePath? { s.objects.first { $0.id == id } as? ShapePath }

    @Test("刪 path 的錨點：點拿掉、前後接起來，點和它的柄都從場景刪掉")
    func deletePathPoint() throws {
        var f = fixture()
        f.stage.deletePoints([f.anchors[1].id])

        let p = try #require(path(f.stage, f.path.id))
        #expect(p.points.map(\.id) == [f.cas[0].id, f.cas[2].id, f.cas[3].id])
        for id in [f.anchors[1].id, f.cas[1].id, f.back.id, f.forth.id] { #expect(!has(f.stage, id)) }
        #expect(has(f.stage, f.anchors[0].id))
    }

    @Test("刪柄端點：只拿掉那根柄，點還在")
    func deleteHandle() throws {
        var f = fixture()
        f.stage.deletePoints([f.back.id])

        let ca = try #require(f.stage.objects.first { $0.id == f.cas[1].id } as? CurveAnchorObject)
        #expect(ca.back == nil)
        #expect(ca.forth?.id == f.forth.id)
        #expect(!has(f.stage, f.back.id))
        #expect(try #require(path(f.stage, f.path.id)).points.count == 4)
    }

    @Test("點刪光：path 也刪掉")
    func deleteAllPoints() {
        var f = fixture()
        f.stage.deletePoints(Set(f.anchors.map(\.id)))
        #expect(path(f.stage, f.path.id) == nil)
        #expect(!f.stage.objects.contains { $0 is AnchorObject || $0 is CurveAnchorObject })
    }

    @Test("刪 shape：連同只有它在用的點；被別的 shape 共用的點留著")
    func deleteShapeKeepsShared() {
        var f = fixture()
        let other = AnchorObject([9, 9, 9])
        let ca = CurveAnchorObject(current: f.anchors[0].idh), cb = CurveAnchorObject(current: other.idh)
        let line  = ShapePath(points: [ca.idh, cb.idh], pointLimit: 2)   // 跟 path 共用第 0 點
        f.stage.objects += [other, ca, cb, line] as [any StageObject]

        f.stage.deleteShapes([f.path.id])
        #expect(path(f.stage, f.path.id) == nil)
        #expect(has(f.stage, f.anchors[0].id))               // line 還在用
        #expect(!has(f.stage, f.anchors[2].id))
        #expect(!has(f.stage, f.back.id))
        #expect(has(f.stage, line.id))
    }

    @Test("刪 camera")
    func deleteCamera() {
        var s = Stage()
        let cam = CameraObject(from: Camera())
        s.objects.append(cam)
        s.deleteShapes([cam.id])
        #expect(!has(s, cam.id))
        #expect(s.objects.contains { $0 is GridShape })      // 不相干的東西不動
    }

    // MARK: - 按鍵

    func workspace() -> (Workspace, Fixture) {
        let f  = fixture()
        let ws = Workspace()
        ws.repo.load(f.stage)
        ws.router.focusTool.focusing   = "stage.detail.canvas"
        ws.router.layerTool.selectionIds = [f.path.id]
        return (ws, f)
    }

    func press(_ ws: Workspace, _ key: KeyEquivalent) {
        ws.run { ws.router.stateTree.run(.inputKey(key, EventModifiers())) }
    }

    @Test("選了點按 ⌫：刪點，path 留著")
    func deleteKeyWithPoint() throws {
        let (ws, f) = workspace()
        ws.router.anchorTool.selectionIds = [f.anchors[2].id]
        press(ws, .delete)

        let p = try #require(path(ws.repo.getStage(), f.path.id))
        #expect(p.points.count == 3)
        #expect(ws.router.anchorTool.selectionIds.isEmpty)
        #expect(ws.router.layerTool.selectionIds == [f.path.id])
    }

    @Test("沒選點、選了 shape 按 ⌫：刪整個 shape")
    func deleteKeyWithShape() {
        let (ws, f) = workspace()
        press(ws, .delete)
        #expect(path(ws.repo.getStage(), f.path.id) == nil)
        #expect(ws.router.layerTool.selectionIds.isEmpty)
    }

    @Test("刪一次 = 一次 mutate")
    func oneMutate() {
        let (ws, _) = workspace()
        press(ws, .delete)
        #expect(ws.repo.revision == 1)
    }
}

extension DeleteTests {
    @Test("選點模式已經在堆疊上（先 pulse 過）按 ⌫：也只刪點，不會連 path 一起刪")
    func deleteKeyFromAnchorMode() throws {
        let (ws, f) = workspace()
        ws.router.anchorTool.selectionIds = [f.anchors[2].id]
        ws.run { ws.router.stateTree.run(.pulse) }           // 像點選 anchor 之後那樣先進選點模式
        #expect(ws.router.stateTag == "anchor.selected")
        press(ws, .delete)

        let p = try #require(path(ws.repo.getStage(), f.path.id))
        #expect(p.points.count == 3)
        #expect(ws.repo.revision == 1)
    }
}

extension DeleteTests {
    @Test("鎖點數量的 path（線段）刪錨點：整個刪掉；刪柄照常")
    func lockedPathDelete() {
        let a = AnchorObject([0, 0, 0]), b = AnchorObject([1, 0, 0]), h = AnchorObject([0.5, 1, 0])
        let ca = CurveAnchorObject(current: a.idh, forth: h.idh), cb = CurveAnchorObject(current: b.idh)
        let segment = ShapePath(points: [ca.idh, cb.idh], pointLimit: 2)

        var s = Stage(); s.objects = [a, b, h, ca, cb, segment]
        s.deletePoints([h.id])                              // 刪柄：線段還在
        #expect(path(s, segment.id)?.points.count == 2)

        s.deletePoints([a.id])                              // 刪錨點：整個刪掉
        #expect(path(s, segment.id) == nil)
        #expect(!s.objects.contains { $0 is AnchorObject || $0 is CurveAnchorObject })
    }

    /// Layer 上 4 條線段 l0…l3（加在預設的格線、三軸後面）
    func layered() -> (Stage, [UUID]) {
        var s = Stage()
        var ids : [UUID] = []
        for i in 0..<4 {
            let objs = Primitives.segment([Double(i), 0, 0].cv3(), [Double(i), 1, 0].cv3())
            s.objects += objs
            ids.append(objs.last!.id)
        }
        return (s, ids)
    }

    @Test("刪物件後選下一個；刪最後一個 → 選前一個；刪光 → 沒有")
    func nextSelection() {
        let (s, l) = layered()
        #expect(s.nextSelection(afterDeleting: [l[1]]) == l[2])
        #expect(s.nextSelection(afterDeleting: [l[1], l[2]]) == l[3])
        #expect(s.nextSelection(afterDeleting: [l[3]]) == l[2])
        #expect(s.nextSelection(afterDeleting: [l[2], l[3]]) == l[1])
        #expect(s.nextSelection(afterDeleting: [l[0], l[2]]) == l[3])
        #expect(s.nextSelection(afterDeleting: Set(l)) == nil)   // 格線、三軸看不到 → 不會選到
    }

    @Test("⌫ 刪 shape 後，Layer 自動選到下一個")
    func routerSelectsNext() {
        let ws = Workspace()
        let (s, l) = layered()
        ws.repo.mutate { $0 = s }
        ws.router.layerTool.selectionIds = [l[1]]
        ws.run { ws.router.deleteSelectedShapes() }
        #expect(ws.router.layerTool.selectionIds == [l[2]])
    }

    @Test("⌘A：沒選東西 → 選所有 shape；選了 shape → 選它的所有錨點（不含柄）")
    func selectAll() {
        let ws = Workspace()
        let f  = fixture()
        let (extra, l) = layered()
        ws.repo.mutate { $0 = f.stage; $0.objects += extra.objects.filter { !($0 is GridShape || $0 is AxisShape) } }
        ws.router.focusTool.focusing = "stage.detail.canvas"

        ws.run { ws.router.selectAll() }
        #expect(ws.router.layerTool.selectionIds == Set([f.path.id] + l))

        ws.router.layerTool.selectionIds = [f.path.id]
        ws.run { ws.router.selectAll() }
        #expect(ws.router.anchorTool.selectionIds == Set(f.anchors.map(\.id)))
        #expect(ws.router.stateTag == "anchor.selected")
    }

    @Test("系統的 Delete 指令（⌫）：選了點 → 刪點，跟按鍵一樣")
    func deleteCommand() {
        let ws = Workspace()
        let f  = fixture()
        ws.repo.mutate { $0 = f.stage }
        ws.router.focusTool.focusing = "stage.detail.canvas"
        ws.router.layerTool.selectionIds  = [f.path.id]
        ws.router.anchorTool.selectionIds = [f.anchors[0].id]
        ws.run { ws.router.deleteCommand() }
        let p = ws.repo.getStage().objects.first { $0.id == f.path.id } as? ShapePath
        #expect(p?.points.count == 3)
    }
}
