//
//  FlyControls.swift
//  Accompany
//

import SwiftUI
import simd

// 按住 Space 進入飛行：WASD 前後左右、Q/E 下上、Shift 加速。按鍵看實體位置，不用切英文輸入法。
struct FlyControls: ViewModifier {
    @Binding var camera: Camera
    var speed: Double = 100     // 每秒幾單位
    var boost: Double = 4       // 按 Shift 的倍率
    var lookSpeed: Double = 0.2 // 手指每移動 1 point 轉幾度
    var lookInvert: Double = 1  // 1 = 轉頭（FPS）、-1 = 拖世界
    var lookSmooth: Double = 60 // 越大越跟手、越小越滑順

    @State private var pendingLook = SIMD2<Double>.zero   // 還沒轉完的 (yaw, pitch) 度數
    @FocusState private var focused: Bool

    // 按鍵、兩指滑動都從 Input 拿；WASD 只在 Viewport 有焦點時才會進到 held。
    private var input: Input { .shared }

    func body(content: Content) -> some View {
        content
            .focusable()
            .focusEffectDisabled()
            .focused($focused)
            .onAppear { focused = true }
            // 用 simultaneous，不然會搶走 Viewport 的點擊選取。
            .simultaneousGesture(TapGesture().onEnded { focused = true })
            .onChange(of: focused, initial: true) {
                input.viewportFocused = focused
                if !focused { input.releaseAll() }
            }
            .onChange(of: input.held.contains(.space)) { if !$1 { pendingLook = .zero } }
            .background { frameLoop }
    }

    // 跟螢幕刷新同步的每幀迴圈，沒按 Space 時暫停，不浪費電。
    @ViewBuilder
    private var frameLoop: some View {
        #if os(macOS)
        FrameLoop(paused: !input.held.contains(.space)) { dt in step(dt) }
        #else
        Color.clear
        #endif
    }

    private func step(_ dt: Double) {
        guard input.held.contains(.space) else { return }

        // 位移不乘 dt。手指往右 → 往右轉；手指往上 → 抬頭。方向反了就把 lookInvert 改成 -1。
        // 觸控板的 delta 是整數 point，慢慢滑時是 0、1、0、1… 直接套會一格一格跳，
        // 所以先存起來，下面每幀平滑地轉過去。
        if input.scroll != .zero {
            pendingLook += SIMD2(input.scroll.x, -input.scroll.y) * lookSpeed * lookInvert
            input.scroll = .zero
        }

        // 每幀轉掉剩餘量的一部分（指數平滑，跟 fps 無關）。
        let k = 1 - exp(-lookSmooth * dt)
        let turn = pendingLook * k
        pendingLook -= turn
        if turn != .zero {
            camera.look(dYaw: Degree(degree: turn.x), dPitch: Degree(degree: turn.y))
        }

        func axis(_ plus: Input.Key, _ minus: Input.Key) -> Double {
            (input.held.contains(plus) ? 1 : 0) - (input.held.contains(minus) ? 1 : 0)
        }
        // View space：相機往 −Z 看，所以 W 是 z = −1。
        let dir = Vec3(axis(.d, .a), axis(.e, .q), axis(.s, .w))
        guard dir != .zero else { return }
        let v = simd_normalize(dir) * speed * (input.shift ? boost : 1)   // 斜走不會比較快
        camera.fly(v.c3(Space.View.self), dt)
    }
}
