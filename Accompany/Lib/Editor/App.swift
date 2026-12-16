import SwiftUI

@main
struct AccompanyApp: App {
    init() {
        #if os(macOS)
        NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            Router.s.nsEventTool.setScrolling(CursorScrolling(
                delta   : CVec2(raw: [event.scrollingDeltaX, event.scrollingDeltaY]),
                precise : event.hasPreciseScrollingDeltas,
                phase   : event.phase,
                momentumPhase : event.momentumPhase,
                mod     : event.modifierFlags.toEventModifiers(),
            ))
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
        .commands {
            CommandMenu("Format") {
                let style    = Router.s.styleTool
                let hasShape = !style.selectedStyles.isEmpty
                Button("Copy Style")  { style.copyStyle() }
                    .keyboardShortcut("c", modifiers: [.command, .option])
                    .disabled(!hasShape)
                Button("Paste Style") { style.pasteStyle() }
                    .keyboardShortcut("v", modifiers: [.command, .option])
                    .disabled(!hasShape || style.copiedStyle == nil)
            }
            CommandMenu("Debug") {
                Button("Stage Round-trip") { Stage.roundTripCheck() }   // 暫時：存檔前的 Codable 測試
            }
        }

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
        .keyboardShortcut("s", modifiers: [.command, .option])
        #endif
    }
}
