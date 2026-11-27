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

    @ObservationIgnored
    private(set) var stage     : Stage = Stage()
    private(set) var dirtiness : Dirtiness = Dirtiness()

    /// 改 stage 的唯一入口：改完標髒、通知 tools。
    func mutate(_ f: (inout Stage) -> Void) {
        f(&stage)
        dirtiness.setDirty()
        Router.s.broadcast(StageUpdate())
    }
}
