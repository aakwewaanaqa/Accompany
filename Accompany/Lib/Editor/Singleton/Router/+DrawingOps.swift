//
//  Router+DrawingOps.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// 繪圖鍵（大多在左手；相機鍵在右手）。相機、選點、預覽三種模式掛同一組，
    /// listenedKeys 也從這裡自動收集 → 新增或整套換鍵位只要改這裡。
    /// 不適用的情況（沒選點時按 h／c／e）各自會什麼都不做
    func makeDrawingOps() -> [OnKeyCallOp] { [
        OnKeyCallOp(key: "a",            onTrigger: { self.addPoint(at: self.canvasTool.cursor) }),
        OnKeyCallOp(key: "h",            onTrigger: { self.toggleHandles() }),
        OnKeyCallOp(key: "c",            onTrigger: { self.alignHandles(.collinear) }),
        OnKeyCallOp(key: "e",            onTrigger: { self.alignHandles(.equalLength) }),
        OnKeyCallOp(key: "z",            onTrigger: { self.toggleClosed() }),        // SVG 的封閉指令
        OnKeyCallOp(key: "f",            onTrigger: { self.faceSelection() }),
        OnKeyCallOp(key: .delete,        onTrigger: { self.deleteSelection() }),
        OnKeyCallOp(key: .deleteForward, onTrigger: { self.deleteSelection() }),
    ] }

    /// 預覽時構圖固定：f（轉相機）不作用
    var previewDrawingOps : [OnKeyCallOp] { drawingOps.filter { $0.key != "f" } }

    /// 不是 OnKeyCallOp、要另外放行的鍵：進入模式（g、v）、拖曳中的鎖軸和確定／結束
    static let modeKeys : Set<KeyEquivalent> = Set(["g", "v", .escape, .return] + dragModeKeys)

    /// macOS 先把這些鍵變成系統指令（⌫ → Delete），畫布的 onKeyPress 收不到。
    /// 改由畫布的 onDeleteCommand 呼叫 deleteCommand()，再照一般按鍵送進狀態機
    static let commandKeys : Set<KeyEquivalent> = [.delete, .deleteForward]

    /// 系統的 Delete 指令 → 當成按了 ⌫（拖曳中、預覽中的規則跟一般按鍵一樣）
    func deleteCommand() {
        stateTree.run(.inputKey(.delete, []))
    }
}
