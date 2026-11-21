//
//  Input.swift
//  Accompany
//

import SwiftUI

// Unity 的 Input + Event.current：整個 app 只有這一個 monitor，原始事件先到這裡。
//   held   按住中的鍵（Input.GetKey），FlyControls 每幀讀
//   press  最新一次按下（Input.GetKeyDown），HandleView / ModalTransform 用 onChange 接
//   scroll 按住 Space 時累積的兩指滑動，FlyControls 拿去轉頭
// 鍵看實體位置（keyCode），注音模式下按 G 還是 G。
@MainActor @Observable
final class Input {
    static let shared = Input()

    enum Key: Hashable { case g, r, x, y, z, esc, enter, space, w, a, s, d, q, e }
    enum Kind: Equatable { case key(Key, shift: Bool), leftMouse, rightMouse }
    // id 讓連按兩次同一個鍵（例如 X、X 解除）也算不同的值，onChange 才會觸發。
    struct Press: Equatable { let id = UUID(); var kind: Kind }

    private(set) var held: Set<Key> = []
    private(set) var press: Press?
    var scroll = SIMD2<Double>.zero
    var viewportFocused = false   // FlyControls 寫；WASD 這些只在 Viewport 有焦點時才搶

    var shift: Bool {
        #if os(macOS)
        NSEvent.modifierFlags.contains(.shift)
        #else
        false
        #endif
    }

    // 失去焦點時收不到放開的事件，清掉免得一直飛。
    func releaseAll() {
        held.removeAll()
        scroll = .zero
    }

    #if os(macOS)
    private static let keys: [UInt16: Key] = [
        5: .g, 15: .r, 7: .x, 16: .y, 6: .z, 53: .esc, 36: .enter, 76: .enter,
        49: .space, 13: .w, 0: .a, 1: .s, 2: .d, 12: .q, 14: .e,
    ]
    private static let fly: Set<Key> = [.space, .w, .a, .s, .d, .q, .e]
    private static let modalOnly: Set<Key> = [.x, .y, .z, .esc, .enter]

    @ObservationIgnored private var monitor: Any?

    private init() {
        monitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .leftMouseDown, .rightMouseDown, .scrollWheel]
        ) { event in
            Input.shared.handle(event)   // local monitor 在 main thread 上呼叫
        }
    }

    // 回傳 nil = 吃掉，不往下傳。
    private func handle(_ event: NSEvent) -> NSEvent? {
        switch event.type {
        case .leftMouseDown, .rightMouseDown:
            // 只在 G / R 中吃掉：左鍵確認、右鍵取消，不然 Viewport 會把它當成點選。
            guard Editor.shared.modal else { return event }
            press = Press(kind: event.type == .leftMouseDown ? .leftMouse : .rightMouse)
            return nil

        case .scrollWheel:
            // SwiftUI 收不到觸控板兩指滑動。按住 Space 才拿來轉頭並吃掉，沒按就照常捲動右邊面板。
            guard held.contains(.space) else { return event }
            // 自然捲動開著時系統會把方向反過來，這裡統一換回「手指往哪動」。
            let flip: Double = event.isDirectionInvertedFromDevice ? 1 : -1
            scroll += SIMD2(Double(event.scrollingDeltaX), Double(event.scrollingDeltaY)) * flip
            return nil

        case .keyUp:
            guard let key = Self.keys[event.keyCode], held.contains(key) else { return event }
            held.remove(key)
            if key == .space { scroll = .zero }
            return nil

        case .keyDown:
            guard let key = Self.keys[event.keyCode], claims(key, event) else { return event }
            held.insert(key)
            // 按住不放的重複不能拿來切換（按住 X 會一直開關），但要吃掉，不然系統會「嗶」。
            if !event.isARepeat { press = Press(kind: .key(key, shift: event.modifierFlags.contains(.shift))) }
            return nil

        default:
            return event
        }
    }

    private func claims(_ key: Input.Key, _ event: NSEvent) -> Bool {
        // 正在 Inspector 打字、或按著 ⌘ ⌥ ⌃（⌘Z、⌘W 之類）就不管。
        if NSApp.keyWindow?.firstResponder is NSText { return false }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if !flags.isDisjoint(with: [.command, .option, .control]) { return false }
        if Self.fly.contains(key) { return viewportFocused }
        if Self.modalOnly.contains(key) { return Editor.shared.modal }
        return true   // G / R
    }
    #else
    private init() {}
    #endif
}
