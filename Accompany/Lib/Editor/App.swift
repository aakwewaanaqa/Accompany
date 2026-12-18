import SwiftUI

@main
struct AccompanyApp: App {
    init() {
        #if os(macOS)
        NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            // scroll 會送到游標底下的視窗：落在背景的文件視窗就不動相機（不然動到的是前景那份）。
            // 面板（Style 等）上 scroll 照舊動 focus 中文件的相機
            if let w = event.window, !w.isKeyWindow, NSDocumentController.shared.document(for: w) != nil {
                return event
            }
            Workspace.focused.run {
                Router.s.nsEventTool.setScrolling(CursorScrolling(
                delta   : CVec2(raw: [event.scrollingDeltaX, event.scrollingDeltaY]),
                precise : event.hasPreciseScrollingDeltas,
                phase   : event.phase,
                momentumPhase : event.momentumPhase,
                mod     : event.modifierFlags.toEventModifiers(),
                ))
            }
            return event
        }
        #endif
    }

    var body: some Scene {
        DocumentGroup(newDocument: StageDocument()) { file in
            DocumentBridge(document: file.$document)
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        #endif
        .commands { EditorCommands() }

        #if os(macOS)
        Window("Transform", id: "transform") {
            TransformTool.Window()
        }
        .windowResizability(.contentSize)
        .keyboardShortcut("t", modifiers: [.command, .option])

        Window("Anchor", id: "anchor") {
            AnchorTool.Window()
        }
        .defaultSize(width: 320, height: 420)
        .keyboardShortcut("a", modifiers: [.command, .option])

        Window("Style", id: "style") {
            StyleTool.Window()
        }
        .defaultSize(width: 280, height: 260)
        .keyboardShortcut("p", modifiers: [.command, .option])   // ⌥⌘P = Paint；⌥⌘S 被系統的 sidebar 吃掉
        #endif
    }
}

/// 選單：作用在目前視窗的文件上
struct EditorCommands : Commands {
    @FocusedValue(\.workspace) var focusedWorkspace

    /// 文件視窗在前景 → 它的 Workspace；面板在前景（沒有 focused value）→ 最後 focus 的文件
    var ws : Workspace { focusedWorkspace ?? Workspace.focused }

    var body : some Commands {
        // 取代系統的 Undo／Redo：用 Repo 自己的快照（見 Repo.undo）
        CommandGroup(replacing: .undoRedo) {
            let repo = ws.repo
            Button("Undo") { ws.run { ws.router.undo() } }
                .keyboardShortcut("z", modifiers: [.command])
                .disabled(!repo.canUndo)
            Button("Redo") { ws.run { ws.router.redo() } }
                .keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!repo.canRedo)
        }
        CommandGroup(after: .saveItem) {
            let _ = ws.repo.dirtiness   // 登記依賴：加／刪相機後選單跟著更新
            Button("Export SVG…") { exportSVG(ws) }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(ws.repo.getStage().firstCamera == nil)
        }
        // 跳到文件視窗的某一塊（JetBrains 式：⌘1 = 側邊工具視窗，Esc／⌘0 回到編輯區）
        CommandGroup(after: .sidebar) {
            Button("Focus Layer")  { ws.router.focusTool.request = FocusTool.layer }
                .keyboardShortcut("1", modifiers: [.command])
            Button("Focus Canvas") { ws.router.focusTool.request = FocusTool.canvas }
                .keyboardShortcut("0", modifiers: [.command])
        }
        CommandMenu("Format") {
            let style    = ws.router.styleTool
            let hasShape = ws.run { !style.selectedStyles.isEmpty }
            Button("Copy Style")  { ws.run { style.copyStyle() } }
                .keyboardShortcut("c", modifiers: [.command, .option])
                .disabled(!hasShape)
            Button("Paste Style") { ws.run { style.pasteStyle() } }
                .keyboardShortcut("v", modifiers: [.command, .option])
                .disabled(!hasShape || style.copiedStyle == nil)
        }
        CommandMenu("Debug") {
            Button("Stage Round-trip") { Stage.roundTripCheck(ws.repo.getStage()) }   // 暫時：存檔前的 Codable 測試
        }
    }
}

/// File → Export SVG…：用場景裡第一台 camera 輸出，存到使用者選的位置
@MainActor
private func exportSVG(_ ws: Workspace) {
    let stage = ws.repo.getStage()
    guard let camera = stage.firstCamera else { return }
    let panel = NSSavePanel()
    panel.allowedContentTypes  = [.svg]
    panel.nameFieldStringValue = "\(camera.name).svg"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do    { try SVGExport.render(stage, camera: camera).write(to: url, atomically: true, encoding: .utf8) }
    catch { NSAlert(error: error).runModal() }
}
