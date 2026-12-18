//
//  Workspace.swift
//  Accompany
//

import SwiftUI

/// 一份文件的編輯器狀態：自己的 Repo（場景）和 Router（tools、按鍵狀態）。
/// 是 class：同一份要被 View、Tool、存檔共用，不能被複製。裡面的資料（Stage 等）照舊是 struct。
/// DocumentBridge 用 @State 持有，每個文件視窗一份。
@MainActor
@Observable
final class Workspace {
    let repo   : Repo
    let router : Router

    init() {
        let repo    = Repo()
        self.repo   = repo
        self.router = Router(repo: repo)     // Router 直接拿自己這份 Repo，不靠 Repo.s
    }

    /// 在這份 Workspace 底下跑 f：期間 Repo.s／Router.s 都指向它，跑完換回原本的（可以巢狀）。
    /// 只能包同步的程式碼。文件視窗的繪圖和事件都要包，背景視窗才不會讀到前景的 Repo。
    @discardableResult
    func run<T>(_ f: () throws -> T) rethrows -> T {
        let previous   = Self.scoped
        Self.scoped    = self
        defer { Self.scoped = previous }
        return try f()
    }
}

extension Workspace {
    /// 最後一個取得 focus 的文件。面板（Transform／Anchor／Style）、scroll、色盤跟著它走。
    /// 可觀察：換文件時讀它的 View 會重畫
    static var focused : Workspace {
        get { FocusSlot.s.workspace }
        set { FocusSlot.s.workspace = newValue }
    }

    /// 過渡用：Repo.s／Router.s 讀這個。在 run 裡 = 那一份，否則 = focused。
    /// 之後 Tool 都改成用參數拿 Workspace，就可以拿掉
    static var current : Workspace { scoped ?? focused }

    /// run 期間的 Workspace（不可觀察：每幀切換不能觸發重畫）
    private static var scoped : Workspace?
}

/// focused 的存放處：要可觀察，所以放在 @Observable 的 instance 屬性上
@MainActor
@Observable
private final class FocusSlot {
    static let s = FocusSlot()
    var workspace = Workspace()     // 還沒開任何文件時的空白 Workspace
}

extension FocusedValues {
    /// 選單用 @FocusedValue(\.workspace) 找到目前視窗的 Workspace
    @Entry var workspace : Workspace?
}
