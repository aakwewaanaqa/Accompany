# Accompany 架構

三件事就夠了。名詞放在最後，查資料或跟人溝通時才需要。

## 1. 資料：只有一份，只能從一個門進去改

- 整個場景是一份 `Stage`（struct），放在 `Repo.s` 裡。
- 讀：`Repo.s.getStage()`；寫：`Repo.s.mutate { f in ... }`。
- 物件之間不直接互相抓，存 id（`IdH` / `RidH`），要用時再查。像 Unity 的 `InstanceID`。

**唯一規則：先在 mutate 外讀好，再進 mutate 寫。**

```swift
// ✅
guard let target = Router.s.camTarget else { return }
Repo.s.mutate { f in f.renderingCamera.orbit(target: target, delta: -1) }

// ❌ mutate 裡讀 stage / 呼叫 handle.get / set → assert 停下
Repo.s.mutate { f in
    guard let target = Router.s.camTarget else { return }
    ...
}
```

為什麼：`Stage` 是 struct，`mutate` 期間它被獨佔寫入。這時候再讀或再寫，會發生「外層寫回時把內層的修改蓋掉」，Swift 用 exclusivity 直接擋下。`isMutating` assert 讓錯誤停在出問題的那一行，訊息也看得懂。

刻意選 struct 不選 class：喜歡嚴格一點，而且之後 undo 可以直接存快照。

## 2. 按鍵：像 Vim 一樣有「模式」

- `StateTree` 是一疊模式卡片，最上面那張決定按鍵的意思。
- 相機模式 → 選到 anchor → 選取模式 → 按 `g` → 拖曳模式；`Esc` 退回上一層。
- 同一個鍵在不同模式做不同事（`o`：相機模式移動相機，拖曳模式移動 anchor）。
- 一組按鍵加上動作是一個 `OnKeyCallOp`；`Router.cameraFlyOps` 是一整套 keymap，可以整套換。
- shift / capsLock 已經反映在字元上（`k`→`K`、`;`→`:`），送進 `StateTree` 前會先拿掉。

## 3. 畫面：每一幀重新算

- 跟 Unity 的 `OnGUI` / `Handles` 一樣，每幀重畫，不保留舊的畫面物件。
- `RenderedAnchor` 是「這一幀畫出來的點」，下一幀就換掉。
- 所以 selection 只記 id（`AnchorTool.selectionIds`），用的時候再從當前幀查；記整個 `RenderedAnchor` 會拿到舊位置。

---

## 名詞對照（查資料用）

| 白話 | 名詞 | 程式碼 |
|---|---|---|
| 只有一份資料、一個門改 | Single Source of Truth / Store（Redux、TCA） | `Repo.s`、`mutate` |
| 唯一寫入口 | Reducer | `mutate` |
| 從 store 讀一小塊 | Selector | `handle.get()` |
| 存 id 不存物件 | Handle | `IdH`、`RidH`（唯讀） |
| 防止 mutate 裡又讀寫 | Reentrancy Guard | `isMutating` |
| 改了才重畫 | Dirty Flag | `dirtiness` |
| 一疊模式卡片 | Pushdown Automaton / Hierarchical State Machine | `StateTree` |
| 一層包一層的按鍵處理 | Decorator / Chain of Responsibility | `StateChain.onKeyCall`、`.guarder` |
| 按鍵加上動作 | Command / Keymap | `OnKeyCallOp`、`cameraFlyOps` |
| 寫起來像 SwiftUI | Result Builder DSL | `@StateBuilder` |
| 全域工具箱 | Singleton / Mediator | `Router.s` |
| 每種編輯行為一個工具 | Strategy（像 Unity `EditorTool`） | `AnchorTool`、`ShapeTool`、`LayerTool` |
| 每幀重算 | Immediate Mode | `RenderedAnchor` |
| 用型別標坐標空間 | Phantom Type | `CVec2<Space.Canvas>`、`CVec3<Space.World>` |
