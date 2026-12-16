//
//  Repo.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/26.
//

import Observation

/// 只有 `dirtiness` 被觀察：重畫時機完全由 `mutate` 決定，改 `stage` 本身不會觸發。
@MainActor
@Observable
final class Repo {
    /// 過渡用：目前這份文件的 Repo（見 Workspace.current）。知道自己是哪份文件的地方直接用 workspace.repo
    static var s : Repo { Workspace.current.repo }

    @ObservationIgnored private var stage      : Stage = Stage()
    @ObservationIgnored private var isMutating : Bool  = false
    private(set) var dirtiness : Dirtiness = Dirtiness()
    /// 只有 mutate 會加：文件靠它判斷「內容改了」（相機移動的 drawCall 不算）
    private(set) var revision  : Int = 0

    /// mutate 期間讀 stage（handle.get / set 都算）會撞 exclusivity；先在這裡擋下，訊息比較好懂。
    func getStage() -> Stage {
        assert(!isMutating, "mutate 裡不能 getStage()（含 handle.get/set）：先在 mutate 外讀好")
        return stage
    }

    /// 改 stage 的唯一入口：改完標髒、通知 tools。
    func mutate(_ f: (inout Stage) -> Void) {
        assert(!isMutating, "mutate 不能巢狀：先在外面讀好，再進 mutate 寫")
        isMutating = true
        f(&stage)
        isMutating = false
        // 標髒要在 isMutating 關掉之後：setDirty 會同步通知觀察者，
        // SwiftUI 可能當場重跑 body（例如 ColorPicker／TextField 的 binding 觸發時）→ body 裡 getStage 會撞 assert
        revision += 1
        dirtiness.setDirty()
    }

    /// 開檔：整份換掉，不算修改（revision 不動）
    func load(_ newStage: Stage) {
        assert(!isMutating, "mutate 裡不能 load")
        stage = newStage
        dirtiness.setDirty()
    }

    /// 改 stage 以外、但會影響畫面的東西（例如相機）：跑完 f 再標髒。
    func drawCall(_ f: () -> Void) {
        f()
        dirtiness.setDirty()
    }
}
