//
//  StageDrawTests.swift
//  AccompanyTests
//
//  Stage 上的畫圖操作：純函式，不需要 Repo／Router 就能測
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("Stage：加點、封閉")
struct StageDrawTests {

    func paths(_ s: Stage) -> [ShapePath] { s.objects.compactMap { $0 as? ShapePath } }

    @Test("沒指定 path：新建一條，回傳新點和新 path")
    func addCreatesPath() throws {
        var s = Stage()
        let r = s.addPoint([1, 2, 3].cv3(), to: nil)
        let path = try #require(paths(s).first)
        #expect(r.newPath == path.id)
        #expect((s.objects.first { $0.id == r.anchor } as? AnchorObject)?.pos.raw == [1, 2, 3])
    }

    @Test("指定 path：接在尾端，不新建")
    func addExtends() throws {
        var s = Stage()
        let first = s.addPoint([0, 0, 0].cv3(), to: nil)
        let second = s.addPoint([1, 0, 0].cv3(), to: first.newPath)
        #expect(second.newPath == nil)
        #expect(paths(s).count == 1)
        #expect(try #require(paths(s).first).points.count == 2)
    }

    @Test("指定的 path 鎖滿了：改成新建")
    func addToFullCreatesNew() {
        var s = Stage()
        s.objects += Primitives.segment([0, 0, 0].cv3(), [1, 0, 0].cv3())
        let segment = paths(s)[0]
        let r = s.addPoint([2, 0, 0].cv3(), to: segment.id)
        #expect(r.newPath != nil)
        #expect(paths(s).count == 2)
    }

    @Test("toggleClosed：path 切換；不是 path 回傳 false")
    func toggleClosed() {
        var s = Stage()
        let r = s.addPoint([0, 0, 0].cv3(), to: nil)
        let toggled = s.toggleClosed(r.newPath!)
        #expect(toggled && paths(s)[0].closed)
        let onAnchor = s.toggleClosed(r.anchor)              // anchor 不是 path
        #expect(!onAnchor)
    }

    @Test("update：找不到或型別不對就不動")
    func updateMisses() {
        var s = Stage()
        let missing = s.update(UUID(), as: ShapePath.self) { p in p.closed = true }
        let grid    = s.objects.first { $0 is GridShape }!
        let wrong   = s.update(grid.id, as: ShapePath.self) { p in p.closed = true }
        #expect(!missing && !wrong)
    }
}

@MainActor
@Suite("Stage：柄")
struct StageHandlesTests {
    /// 直線 path (0,0,0) → (3,0,0) → (6,0,0)
    func stage() -> (Stage, ShapePath, [AnchorObject]) {
        var s = Stage()
        let anchors = [Vec3(0, 0, 0), [3, 0, 0], [6, 0, 0]].map { AnchorObject($0) }
        let cas = anchors.map { CurveAnchorObject(current: $0.idh) }
        let path = ShapePath(points: cas.map(\.idh))
        s.objects += anchors as [any StageObject] + cas + [path]
        return (s, path, anchors)
    }

    @Test("toggleHandles 不需要 Repo：直接在 Stage 上長柄、拿掉")
    func toggleWithoutRepo() {
        var (s, path, anchors) = stage()
        let added = s.toggleHandles(points: [anchors[1].id], in: [path.id])
        #expect(added.changed && added.removed.isEmpty)
        #expect(s.objects.filter { $0 is AnchorObject }.count == 5)

        let removed = s.toggleHandles(points: [anchors[1].id], in: [path.id])
        #expect(removed.changed && removed.removed.count == 2)
        #expect(s.objects.filter { $0 is AnchorObject }.count == 3)
    }

    @Test("沒有東西可改：回報 changed = false")
    func nothingChanged() {
        var (s, path, anchors) = stage()
        let r = s.toggleHandles(points: [anchors[1].id], in: [])        // 沒指定 path
        let aligned = s.alignHandles(.collinear, selection: [anchors[1].id], in: [path.id])   // 沒有柄
        #expect(!r.changed && !aligned)
    }
}

@MainActor
@Suite("Repo.mutateIfChanged")
struct MutateIfChangedTests {
    @Test("回傳 false：不寫回、不標髒、不進 undo")
    func unchanged() {
        let repo = Repo()
        let did = repo.mutateIfChanged { s in s.objects.removeAll(); return false }
        #expect(!did)
        #expect(repo.revision == 0 && !repo.canUndo)
        #expect(!repo.getStage().objects.isEmpty)           // 副本上的修改被丟掉
    }

    @Test("回傳 true：寫回、標髒、可以 undo")
    func changed() {
        let repo = Repo()
        let did = repo.mutateIfChanged { s in s.objects.removeAll(); return true }
        #expect(did)
        #expect(repo.getStage().objects.isEmpty)
        #expect(repo.revision == 1 && repo.canUndo)
    }
}
