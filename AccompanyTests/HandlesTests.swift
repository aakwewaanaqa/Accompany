//
//  HandlesTests.swift
//  AccompanyTests
//
//  h：選取的 path 點加上／拿掉兩根柄
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("加柄（h）")
struct HandlesTests {

    /// 一條沒有柄的直線 path：(0,0,0) → (3,0,0) → (6,0,0)，path 已選取
    func workspace(_ ps: [Vec3] = [[0, 0, 0], [3, 0, 0], [6, 0, 0]], closed: Bool = false) -> (Workspace, ShapePath) {
        let ws      = Workspace()
        let anchors = ps.map { AnchorObject($0) }
        let cas     = anchors.map { CurveAnchorObject(current: $0.idh) }
        let path    = ShapePath(points: cas.map(\.idh), closed: closed)
        ws.repo.mutate { $0.objects += anchors as [any StageObject] + cas + [path] }
        ws.router.layerTool.selectionIds = [path.id]
        return (ws, path)
    }

    func point(_ ws: Workspace, _ path: ShapePath, _ i: Int) -> CurveAnchorObject? {
        ws.run { path.points[i].get() }
    }

    func pos(_ ws: Workspace, _ h: IdH<AnchorObject>?) -> Vec3? {
        ws.run { h?.get()?.pos.raw }
    }

    func select(_ ws: Workspace, _ path: ShapePath, _ indices: [Int]) {
        ws.router.anchorTool.selectionIds = Set(indices.compactMap { point(ws, path, $0)?.current.id })
    }

    func near(_ a: Vec3?, _ b: Vec3) -> Bool { a.map { ($0 - b).length < 1e-9 } ?? false }

    @Test("中間的點：柄沿前後鄰點方向，長度 = 到鄰點距離的 1/3")
    func middlePoint() throws {
        let (ws, path) = workspace()
        select(ws, path, [1])
        ws.run { ws.router.toggleHandles() }

        let p = try #require(point(ws, path, 1))
        #expect(near(pos(ws, p.back),  [2, 0, 0]))
        #expect(near(pos(ws, p.forth), [4, 0, 0]))
        #expect(ws.repo.revision == 2)                       // 建立 1 次 + 加柄 1 次
    }

    @Test("頭尾的點：沿唯一的鄰點方向長出對稱的柄")
    func endPoints() throws {
        let (ws, path) = workspace()
        select(ws, path, [0, 2])
        ws.run { ws.router.toggleHandles() }

        let first = try #require(point(ws, path, 0))
        #expect(near(pos(ws, first.back),  [-1, 0, 0]))
        #expect(near(pos(ws, first.forth), [ 1, 0, 0]))
        let last = try #require(point(ws, path, 2))
        #expect(near(pos(ws, last.back),  [5, 0, 0]))
        #expect(near(pos(ws, last.forth), [7, 0, 0]))
    }

    @Test("封閉的 path：頭尾的點把另一端當鄰點")
    func closedPathWraps() throws {
        let (ws, path) = workspace([[0, 0, 0], [3, 0, 0], [3, 3, 0]], closed: true)
        select(ws, path, [0])
        ws.run { ws.router.toggleHandles() }
        let p = try #require(point(ws, path, 0))
        // 前一點 (3,3,0)、後一點 (3,0,0) → 方向朝 -y
        let back = try #require(pos(ws, p.back)), forth = try #require(pos(ws, p.forth))
        #expect(back.y > 0 && forth.y < 0)
    }

    @Test("已經有柄：再按一次拿掉，柄端點也從場景刪掉")
    func toggleRemoves() throws {
        let (ws, path) = workspace()
        select(ws, path, [1])
        ws.run { ws.router.toggleHandles() }
        let handleIds = try #require(point(ws, path, 1)).forth.map { [$0.id] } ?? []

        ws.run { ws.router.toggleHandles() }
        let p = try #require(point(ws, path, 1))
        #expect(p.back == nil && p.forth == nil)
        #expect(!ws.repo.getStage().objects.contains { handleIds.contains($0.id) })
    }

    @Test("加柄後 path 那兩段變成曲線（segments 帶控制點）")
    func segmentsBecomeCurves() throws {
        let (ws, path) = workspace()
        select(ws, path, [1])
        ws.run { ws.router.toggleHandles() }
        let current = try #require(ws.repo.getStage().objects.first { $0.id == path.id } as? ShapePath)
        let segs = try #require(ws.run {
            current.segments({ IdH<CurveAnchorObject>(id: $0).get() }, { IdH<AnchorObject>(id: $0).get()?.pos })
        })
        #expect(segs[0].p2 != nil)                           // 第 1 段結尾 = 中間點的 back 柄
        #expect(segs[1].p1 != nil)                           // 第 2 段開頭 = 中間點的 forth 柄
    }

    @Test("沒選點、或只有一個點的 path：什麼都不做")
    func nothingToDo() {
        let (ws, _) = workspace()
        ws.run { ws.router.toggleHandles() }                 // 沒選點
        #expect(ws.repo.revision == 1)

        let (single, one) = workspace([[0, 0, 0]])
        select(single, one, [0])
        single.run { single.router.toggleHandles() }         // 沒有鄰點
        #expect(single.repo.revision == 1)
    }
}

@MainActor
@Suite("柄對齊（c 共線、e 等長）")
struct HandleAlignTests {
    /// 中間點 (3,0,0) 有柄：back 移到 (2,1,0)（長度 √2、不共線），forth 在 (4,0,0)（長度 1）
    func setup() throws -> (Workspace, back: IdH<AnchorObject>, forth: IdH<AnchorObject>, current: IdH<AnchorObject>) {
        let (ws, path) = HandlesTests().workspace()
        HandlesTests().select(ws, path, [1])
        ws.run { ws.router.toggleHandles() }
        let p = try #require(HandlesTests().point(ws, path, 1))
        let b = try #require(p.back), f = try #require(p.forth)
        ws.repo.mutate { s in
            let i = s.objects.firstIndex { $0.id == b.id }!
            var a = s.objects[i] as! AnchorObject
            a.pos = [2, 1, 0].cv3()
            s.objects[i] = a
        }
        return (ws, b, f, p.current)
    }

    func pos(_ ws: Workspace, _ h: IdH<AnchorObject>) -> Vec3 { ws.run { h.get()!.pos.raw } }
    func near(_ a: Vec3, _ b: Vec3) -> Bool { (a - b).length < 1e-9 }

    @Test("c，選 back：以 back 為準拉直 forth，forth 長度不變")
    func collinearFromBack() throws {
        let (ws, b, f, _) = try setup()
        ws.router.anchorTool.selectionIds = [b.id]
        ws.run { ws.router.alignHandles(.collinear) }
        let r : Double = 1.0 / 2.0.squareRoot()
        #expect(near(pos(ws, f), [3 + r, -r, 0]))
        #expect(near(pos(ws, b), [2, 1, 0]))                 // 基準那根不動
    }

    @Test("c，選錨點：以 forth 為準拉直 back，back 長度不變")
    func collinearFromAnchor() throws {
        let (ws, b, f, c) = try setup()
        ws.router.anchorTool.selectionIds = [c.id]
        ws.run { ws.router.alignHandles(.collinear) }
        #expect(near(pos(ws, b), [3 - 2.0.squareRoot(), 0, 0]))
        #expect(near(pos(ws, f), [4, 0, 0]))
    }

    @Test("e，選 forth：back 長度改成跟 forth 一樣，方向不變")
    func equalFromForth() throws {
        let (ws, b, f, _) = try setup()
        ws.router.anchorTool.selectionIds = [f.id]
        ws.run { ws.router.alignHandles(.equalLength) }
        let r : Double = 1.0 / 2.0.squareRoot()
        #expect(near(pos(ws, b), [3 - r, r, 0]))
    }

    @Test("e，選錨點：兩根都改成平均長度")
    func equalFromAnchor() throws {
        let (ws, b, f, c) = try setup()
        ws.router.anchorTool.selectionIds = [c.id]
        ws.run { ws.router.alignHandles(.equalLength) }
        let len = (2.0.squareRoot() + 1) / 2
        #expect(abs((pos(ws, b) - [3, 0, 0]).length - len) < 1e-9)
        #expect(abs((pos(ws, f) - [3, 0, 0]).length - len) < 1e-9)
    }

    @Test("沒有柄的點：c／e 不做事")
    func noHandlesNoop() {
        let (ws, path) = HandlesTests().workspace()
        HandlesTests().select(ws, path, [1])
        ws.run { ws.router.alignHandles(.collinear) }
        ws.run { ws.router.alignHandles(.equalLength) }
        #expect(ws.repo.revision == 1)
    }
}

@MainActor
@Suite("柄的角色標示")
struct HandleRoleTests {
    @Test("roles：每個把手對應到第幾個點、anchor／back／forth")
    func roles() {
        let a0 = AnchorObject([0, 0, 0]), a1 = AnchorObject([1, 0, 0])
        let b1 = AnchorObject([0.5, 0, 0]), f1 = AnchorObject([1.5, 0, 0])
        let cas = [CurveAnchorObject(current: a0.idh),
                   CurveAnchorObject(current: a1.idh, back: b1.idh, forth: f1.idh)]
        let r = HandleRole.roles(cas)

        #expect(r.count == 4)
        #expect(r[a0.id]?.index == 0 && r[a0.id]?.role == .anchor)
        #expect(r[a1.id]?.index == 1 && r[a1.id]?.role == .anchor)
        #expect(r[b1.id]?.index == 1 && r[b1.id]?.role == .back)
        #expect(r[f1.id]?.index == 1 && r[f1.id]?.role == .forth)
    }

    @Test("符號：back 一點、forth 兩點（跟畫面上的小點一致）")
    func marks() {
        #expect(HandleRole.back.mark  == "·")
        #expect(HandleRole.forth.mark == "··")
    }
}
