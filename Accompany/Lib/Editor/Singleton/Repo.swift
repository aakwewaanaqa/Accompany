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
    static let s = Repo()

    @ObservationIgnored private var stage      : Stage = Stage()
    @ObservationIgnored private var isMutating : Bool  = false
    private(set) var dirtiness : Dirtiness = Dirtiness()

    /// mutate 期間讀 stage（handle.get / set 都算）會撞 exclusivity；先在這裡擋下，訊息比較好懂。
    func getStage() -> Stage {
        assert(!isMutating, "mutate 裡不能 getStage()（含 handle.get/set）：先在 mutate 外讀好")
        return stage
    }

    /// 改 stage 的唯一入口：改完標髒、通知 tools。
    func mutate(_ f: (inout Stage) -> Void) {
        assert(!isMutating, "mutate 不能巢狀：先在外面讀好，再進 mutate 寫")
        isMutating = true
        defer { isMutating = false }
        f(&stage)
        dirtiness.setDirty()
    }

    /// 改 stage 以外、但會影響畫面的東西（例如相機）：跑完 f 再標髒。
    func drawCall(_ f: () -> Void) {
        f()
        dirtiness.setDirty()
    }
}
