//
//  StateChainTests.swift
//  AccompanyTests
//
//  onKeyCall：模式不成立就不執行；執行了就吃掉鍵（不會傳到上一層再處理一次）
//

import Testing
import SwiftUI
@testable import Accompany

@MainActor
@Suite("StateChain：onKeyCall")
struct StateChainTests {

    final class Log { var calls : [String] = [] }

    @Test("模式不成立（guarder 失敗）：不執行，交給下一個模式")
    func guardFailsSkips() {
        let log = Log()
        var tree = StateTree {
            StateChain { }
            .guarder { false }
            .onKeyCall("a") { log.calls.append("first") }
            StateChain { }
            .onKeyCall("a") { log.calls.append("second") }
        }
        tree.run(.inputKey("a", EventModifiers()))
        #expect(log.calls == ["second"])
    }

    @Test("執行後模式失效：鍵已經吃掉，不會再被上一層處理")
    func consumedEvenIfInvalidated() {
        let log  = Log()
        var valid = true
        var tree = StateTree {
            StateChain { }
            .onKeyCall("d") { log.calls.append("parent") }
            .onPredict { valid } next: {
                StateChain { }
                .guarder { valid }
                .onKeyCall("d") { log.calls.append("child"); valid = false }   // 像 ⌫ 清掉選取
            }
        }
        tree.run(.pulse)                                     // 進到子模式
        tree.run(.inputKey("d", EventModifiers()))
        #expect(log.calls == ["child"])

        tree.run(.inputKey("d", EventModifiers()))           // 子模式已失效 → 彈出，這次輪到上一層
        #expect(log.calls == ["child", "parent"])
    }
}

@MainActor
@Suite("繪圖鍵集中在 drawingOps")
struct DrawingOpsTests {
    @Test("所有繪圖鍵、相機鍵和模式鍵都會被畫布放行")
    func listenedKeysCoverOps() {
        let r = Router()
        let keys = r.listenedKeys
        for op in r.drawingOps + r.cameraFlyOps { #expect(keys.contains(op.key) || Router.commandKeys.contains(op.key)) }
        #expect(keys.isDisjoint(with: Router.commandKeys))    // 走系統指令的鍵不能兩條路都收
        for k in Router.modeKeys { #expect(keys.contains(k)) }
    }

    @Test("同一個鍵不會在 drawingOps 和相機鍵裡重複")
    func noDuplicateKeys() {
        let r = Router()
        let all = (r.drawingOps + r.cameraFlyOps).map { "\($0.key.character)\($0.mod.rawValue)" }
        #expect(Set(all).count == all.count)
    }

    @Test("預覽模式拿掉 f，其他繪圖鍵都在")
    func previewOps() {
        let r = Router()
        let keys = r.previewDrawingOps.map(\.key)
        #expect(!keys.contains("f"))
        #expect(keys.count == r.drawingOps.count - 1)
    }
}
