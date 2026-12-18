//
//  DragCancelTests.swift
//  AccompanyTests
//
//  拖曳中 Esc／⌘Z = 取消：點回到拖曳前、直接回到選點模式、不留 redo
//

import Testing
import SwiftUI
@testable import Accompany

@MainActor
@Suite("取消拖曳（Esc／⌘Z）")
struct DragCancelTests {

    /// 一個點、已選取、畫布有 focus，已經在選點模式
    func setup() -> (Workspace, AnchorObject) {
        let ws = Workspace()
        let a  = AnchorObject([0, 0, 0])
        ws.repo.mutate { $0.objects.append(a) }             // 步驟 1
        ws.router.focusTool.focusing     = "stage.detail.canvas"
        ws.router.anchorTool.selectionIds = [a.id]
        ws.run { ws.router.stateTree.run(.pulse) }
        return (ws, a)
    }

    func press(_ ws: Workspace, _ key: KeyEquivalent) {
        ws.run { ws.router.stateTree.run(.inputKey(key, EventModifiers())) }
    }

    /// 模擬拖曳中的移動（拖曳實際上也是一連串 mutate）
    func move(_ ws: Workspace, _ a: AnchorObject, _ x: Double) {
        ws.repo.mutate { s in s.update(a.id, as: AnchorObject.self) { $0.pos = [x, 0, 0].cv3() } }
    }

    func x(_ ws: Workspace, _ a: AnchorObject) -> Double? {
        (ws.repo.getStage().objects.first { $0.id == a.id } as? AnchorObject)?.pos.x
    }

    @Test("Esc：點回到拖曳前、回到選點模式、不留 redo、undo 歷史不變")
    func escapeCancels() {
        let (ws, a) = setup()
        press(ws, "g")
        #expect(ws.router.stateTag == "anchor.dragging")
        move(ws, a, 1); move(ws, a, 2)

        press(ws, .escape)
        #expect(x(ws, a) == 0)
        #expect(ws.router.stateTag == "anchor.selected")
        #expect(!ws.repo.canRedo)
        ws.repo.undo()                                       // 下一步 undo 是「加點」，拖曳像沒發生過
        #expect(x(ws, a) == nil)
    }

    @Test("鎖軸中 Esc：整段取消，不會只退回自由拖曳")
    func escapeInAxisMode() {
        let (ws, a) = setup()
        press(ws, "g")
        press(ws, "x")
        #expect(ws.router.stateTag == "anchor.dragging.x")
        move(ws, a, 3)

        press(ws, .escape)
        #expect(x(ws, a) == 0)
        #expect(ws.router.stateTag == "anchor.selected")
    }

    @Test("拖曳中 ⌘Z：跟 Esc 一樣取消，馬上回到選點模式")
    func undoCancels() {
        let (ws, a) = setup()
        press(ws, "g")
        move(ws, a, 5)

        ws.run { ws.router.undo() }
        #expect(x(ws, a) == 0)
        #expect(ws.router.stateTag == "anchor.selected")
        #expect(!ws.repo.canRedo)
    }

    @Test("按了 g 還沒移動就取消：什麼都不改")
    func cancelWithoutMoving() {
        let (ws, a) = setup()
        let revision = ws.repo.revision
        press(ws, "g")
        press(ws, .escape)
        #expect(ws.repo.revision == revision)
        #expect(x(ws, a) == 0)
        #expect(ws.router.stateTag == "anchor.selected")
    }

    @Test("Return 照舊是確定：留下結果，之後 ⌘Z 一步回去")
    func returnConfirms() {
        let (ws, a) = setup()
        press(ws, "g")
        move(ws, a, 1); move(ws, a, 2)
        press(ws, .return)
        #expect(x(ws, a) == 2)
        #expect(ws.router.stateTag == "anchor.selected")

        ws.run { ws.router.undo() }
        #expect(x(ws, a) == 0)
    }
}
