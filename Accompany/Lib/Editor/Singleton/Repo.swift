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
    /// 只有 mutate（和 undo／redo）會加：文件靠它判斷「內容改了」（相機移動的 drawCall 不算）
    private(set) var revision  : Int = 0

    /// Undo：每次 mutate 前存一份快照（Stage 是 struct，存起來就是一份完整的舊版本）
    @ObservationIgnored private var undoStack : [Stage] = []
    @ObservationIgnored private var redoStack : [Stage] = []
    /// 選單要知道能不能按：可觀察
    private(set) var canUndo : Bool = false
    private(set) var canRedo : Bool = false
    static let undoLimit = 200

    /// 合併成一步：群組開著時，只有第一次 mutate 存快照（g 拖曳整段 = 一步 undo）
    @ObservationIgnored private var groupOpen     : Bool = false
    @ObservationIgnored private var groupRecorded : Bool = false

    /// mutate 期間讀 stage（handle.get / set 都算）會撞 exclusivity；先在這裡擋下，訊息比較好懂。
    func getStage() -> Stage {
        assert(!isMutating, "mutate 裡不能 getStage()（含 handle.get/set）：先在 mutate 外讀好")
        return stage
    }

    /// 改 stage 的唯一入口：改完標髒、通知 tools。f 的回傳值會原樣傳回（例如新建物件的 id）
    @discardableResult
    func mutate<T>(_ f: (inout Stage) -> T) -> T {
        assert(!isMutating, "mutate 不能巢狀：先在外面讀好，再進 mutate 寫")
        if !groupOpen || !groupRecorded {
            pushUndo(stage)
            groupRecorded = true
        }
        isMutating = true
        let result = f(&stage)
        isMutating = false
        // 標髒要在 isMutating 關掉之後：setDirty 會同步通知觀察者，
        // SwiftUI 可能當場重跑 body（例如 ColorPicker／TextField 的 binding 觸發時）→ body 裡 getStage 會撞 assert
        revision += 1
        dirtiness.setDirty()
        return result
    }

    /// 先在副本上試：f 回傳 true（真的改了）才寫回、標髒、進 undo；false 就當沒發生。
    /// 給「可能什麼都不做」的操作用（例如點沒有柄時按 c）
    @discardableResult
    func mutateIfChanged(_ f: (inout Stage) -> Bool) -> Bool {
        var copy = getStage()
        guard f(&copy) else { return false }
        mutate { $0 = copy }
        return true
    }

    /// 開檔：整份換掉，不算修改（revision 不動），也不能 undo 回開檔前
    func load(_ newStage: Stage) {
        assert(!isMutating, "mutate 裡不能 load")
        stage = newStage
        undoStack = []; redoStack = []
        updateCanUndo()
        dirtiness.setDirty()
    }

    // MARK: - Undo

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(stage)
        restore(previous)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(stage)
        restore(next)
    }

    /// 從這裡開始的 mutate 合成一步，直到 endUndoGroup
    func beginUndoGroup() { groupOpen = true;  groupRecorded = false }
    func endUndoGroup()   { groupOpen = false; groupRecorded = false }
    var isUndoGroupOpen : Bool { groupOpen }

    /// 取消群組：換回群組開始前的快照（例如拖曳前），然後關掉群組。
    /// 當作沒發生過：不留 redo、也不算一步 undo。群組裡還沒改過東西 → 只關掉
    func cancelUndoGroup() {
        defer { endUndoGroup() }
        guard groupOpen, groupRecorded, let before = undoStack.popLast() else { return }
        assert(!isMutating, "mutate 裡不能取消")
        stage = before
        updateCanUndo()
        revision += 1                        // 內容換回去了：文件也要跟著存
        dirtiness.setDirty()
    }

    private func pushUndo(_ old: Stage) {
        undoStack.append(old)
        if undoStack.count > Repo.undoLimit { undoStack.removeFirst() }
        redoStack = []                       // 有新的修改 → 原本可以 redo 的就作廢
        updateCanUndo()
    }

    /// undo／redo 也算修改：revision 加一，文件會存檔
    private func restore(_ s: Stage) {
        assert(!isMutating, "mutate 裡不能 undo／redo")
        // 不關群組（拖曳還沒結束），只重設成「還沒存快照」：
        // 拖到一半按 ⌘Z 之後繼續拖的那段，會重新合成一步（關掉的話每個游標移動都變一步）
        groupRecorded = false
        stage = s
        updateCanUndo()
        revision += 1
        dirtiness.setDirty()
    }

    private func updateCanUndo() {
        if canUndo != !undoStack.isEmpty { canUndo = !undoStack.isEmpty }
        if canRedo != !redoStack.isEmpty { canRedo = !redoStack.isEmpty }
    }

    /// 改 stage 以外、但會影響畫面的東西（例如相機）：跑完 f 再標髒。
    func drawCall(_ f: () -> Void) {
        f()
        dirtiness.setDirty()
    }
}
