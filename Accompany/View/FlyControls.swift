//
//  FlyControls.swift
//  Accompany
//

import SwiftUI
import simd

// 按住 Space 進入飛行：WASD 前後左右、Q/E 下上、Shift 加速。
struct FlyControls: ViewModifier {
    @Binding var camera: Camera
    var speed: Double = 100     // 每秒幾單位
    var boost: Double = 4       // 按 Shift 的倍率
    var lookSpeed: Double = 0.2 // 手指每移動 1 point 轉幾度
    var lookInvert: Double = 1  // 1 = 轉頭（FPS）、-1 = 拖世界
    var lookSmooth: Double = 25 // 越大越跟手、越小越滑順

    @State private var held: Set<String> = []
    @State private var pendingLook = SIMD2<Double>.zero   // 還沒轉完的 (yaw, pitch) 度數
    @FocusState private var focused: Bool

    private static let keys: Set<String> = [" ", "w", "a", "s", "d", "q", "e"]

    func body(content: Content) -> some View {
        content
            .focusable()
            .focusEffectDisabled()
            .focused($focused)
            .onAppear { focused = true }
            .onTapGesture { focused = true }
            // 失去焦點時收不到放開的事件，清掉免得一直飛。
            .onChange(of: focused) { if !focused { held.removeAll() } }
            // .repeat 也要接下來回 .handled，不然按住時系統每次重複都會「嗶」一下。
            .onKeyPress(phases: .all) { press in
                let key = press.characters.lowercased()   // Shift+W 會變成 "W"
                guard Self.keys.contains(key) else { return .ignored }
                switch press.phase {
                case .down: held.insert(key)
                case .up:
                    held.remove(key)
                    if key == " " { pendingLook = .zero }
                default:    break
                }
                return .handled
            }
            .background { frameLoop }
            #if os(macOS)
            .onAppear  { installScrollMonitor() }
            .onDisappear { removeScrollMonitor() }
            #endif
    }

    #if os(macOS)
    @State private var scrollMonitor: Any?

    // SwiftUI 收不到觸控板兩指滑動，只能跟 AppKit 要：攔下整個 app 的 scroll 事件。
    // 按住 Space 時拿來轉頭並吃掉（回傳 nil）；沒按就原樣放行，右邊面板照常捲動。
    private func installScrollMonitor() {
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            guard held.contains(" ") else { return event }
            // 自然捲動開著時系統會把方向反過來，這裡統一換回「手指往哪動」。
            let flip: Double = event.isDirectionInvertedFromDevice ? 1 : -1
            let dx = Double(event.scrollingDeltaX) * flip
            let dy = Double(event.scrollingDeltaY) * flip
            // 位移不乘 dt。手指往右 → 往右轉；手指往上 → 抬頭。方向反了就把 lookInvert 改成 -1。
            // 觸控板的 delta 是整數 point，慢慢滑時是 0、1、0、1… 直接套會一格一格跳，
            // 所以先存起來，交給每幀的 step 平滑地轉過去。
            pendingLook += SIMD2(dx, -dy) * lookSpeed * lookInvert
            return nil
        }
    }

    private func removeScrollMonitor() {
        if let scrollMonitor { NSEvent.removeMonitor(scrollMonitor) }
        scrollMonitor = nil
    }
    #endif

    // 跟螢幕刷新同步的每幀迴圈，沒按 Space 時暫停，不浪費電。
    @ViewBuilder
    private var frameLoop: some View {
        #if os(macOS)
        FrameLoop(paused: !held.contains(" ")) { dt in step(dt) }
        #else
        Color.clear
        #endif
    }

    private func step(_ dt: Double) {
        guard held.contains(" ") else { return }

        // 每幀轉掉剩餘量的一部分（指數平滑，跟 fps 無關）。
        let k = 1 - exp(-lookSmooth * dt)
        let turn = pendingLook * k
        pendingLook -= turn
        if turn != .zero {
            camera.look(dYaw: Degree(degree: turn.x), dPitch: Degree(degree: turn.y))
        }

        func axis(_ plus: String, _ minus: String) -> Double {
            (held.contains(plus) ? 1 : 0) - (held.contains(minus) ? 1 : 0)
        }
        // View space：相機往 −Z 看，所以 W 是 z = −1。
        let dir = Vec3(axis("d", "a"), axis("e", "q"), axis("s", "w"))
        guard dir != .zero else { return }
        let v = simd_normalize(dir) * speed * (shiftDown ? boost : 1)   // 斜走不會比較快
        camera.fly(v.toCVec3(Space.View.self), dt)
    }

    private var shiftDown: Bool {
        #if os(macOS)
        NSEvent.modifierFlags.contains(.shift)
        #else
        false
        #endif
    }
}
