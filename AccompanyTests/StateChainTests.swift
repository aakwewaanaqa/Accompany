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
