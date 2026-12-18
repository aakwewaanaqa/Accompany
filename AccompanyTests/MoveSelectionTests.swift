//
//  MoveSelectionTests.swift
//  AccompanyTests
//
//  Anchor 面板輸入座標：一個點 = 移到那裡；多個點 = 中心移過去、整組平移
//

import Testing
import Foundation
import simd
@testable import Accompany

@MainActor
@Suite("輸入座標移點")
struct MoveSelectionTests {
    func stage() -> (Stage, [AnchorObject]) {
        let anchors = [Vec3(0, 0, 0), [2, 4, 0], [4, 2, 6]].map { AnchorObject($0) }
        var s = Stage()
        s.objects += anchors as [any StageObject]
        return (s, anchors)
    }

    func pos(_ s: Stage, _ id: UUID) -> Vec3? { (s.objects.first { $0.id == id } as? AnchorObject)?.pos.raw }

    @Test("一個點：那一軸改成輸入的值，其他軸不動")
    func single() {
        var (s, a) = stage()
        let changed = s.moveCenter([a[1].id], axis: 0, to: 10)
        #expect(changed)
        #expect(pos(s, a[1].id) == Vec3(10, 4, 0))
        #expect(pos(s, a[0].id) == Vec3(0, 0, 0))
    }

    @Test("多個點：中心移到輸入的值，相對位置不變")
    func median() {
        var (s, a) = stage()
        let changed = s.moveCenter([a[0].id, a[2].id], axis: 2, to: 10)   // 中心 z = 3 → 10，整組 +7
        #expect(changed)
        #expect(pos(s, a[0].id) == Vec3(0, 0, 7))
        #expect(pos(s, a[2].id) == Vec3(4, 2, 13))
        #expect(pos(s, a[1].id) == Vec3(2, 4, 0))
    }

    @Test("值沒變、沒選點、軸不對：不改")
    func noop() {
        var (s, a) = stage()
        let same  = s.moveCenter([a[1].id], axis: 1, to: 4)
        let none  = s.moveCenter([], axis: 0, to: 1)
        let bad   = s.moveCenter([a[1].id], axis: 3, to: 1)
        #expect(!same && !none && !bad)
    }

    @Test("Router：一次輸入 = 一步 undo；值沒變不進 undo")
    func undoStep() {
        let ws = Workspace()
        let (s, a) = stage()
        ws.repo.load(s)
        ws.router.anchorTool.selectionIds = [a[1].id]

        ws.run { ws.router.moveSelection(axis: 1, to: 4) }        // 沒變
        #expect(!ws.repo.canUndo)
        ws.run { ws.router.moveSelection(axis: 1, to: -1) }
        #expect(pos(ws.repo.getStage(), a[1].id) == Vec3(2, -1, 0))
        ws.repo.undo()
        #expect(pos(ws.repo.getStage(), a[1].id) == Vec3(2, 4, 0))
    }
}
