//
//  Input.swift
//  Accompany
//

import SwiftUI
#if os(macOS)
import Carbon.HIToolbox   // kVK_ 開頭的實體鍵位代碼
#endif

// Unity 的 Input + Event.current：整個 app 只有這一個 monitor，原始事件先到這裡。
//   held   按住中的鍵（Input.GetKey），FlyControls 每幀讀
//   press  最新一次按下（Input.GetKeyDown），HandleView / ModalTransform 用 onChange 接
//   scroll 按住 Space 時累積的兩指滑動，FlyControls 拿去轉頭
// 鍵看實體位置（keyCode），注音模式下按 G 還是 G。
@MainActor @Observable
final class Input {
    static let s = Input()

    enum Key: Hashable { case g, r, x, y, z, esc, enter, space, w, a, s, d, q, e,
                              one, two, three, four, five, six, seven, eight, nine, zero,
                              t, u, i, o, p, f, h, j, k, l, semicolon,
                              c, v, b, n, m, comma, dot, slash, grave,
                              
                              upArrow  ,
                              leftArrow,
                              downArrow,
                              rightArrow
    }
    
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
    private static let keys: [UInt16: Key] = Dictionary(uniqueKeysWithValues: [
        (kVK_ANSI_G, .g), (kVK_ANSI_R, .r), (kVK_ANSI_X, .x), (kVK_ANSI_Y, .y), (kVK_ANSI_Z, .z),
        (kVK_Escape, .esc), (kVK_Return, .enter), (kVK_ANSI_KeypadEnter, .enter), (kVK_Space, .space),
        (kVK_ANSI_W, .w), (kVK_ANSI_A, .a), (kVK_ANSI_S, .s), (kVK_ANSI_D, .d), (kVK_ANSI_Q, .q), (kVK_ANSI_E, .e),
        (kVK_ANSI_1, .one), (kVK_ANSI_2, .two), (kVK_ANSI_3, .three), (kVK_ANSI_4, .four), (kVK_ANSI_5, .five),
        (kVK_ANSI_6, .six), (kVK_ANSI_7, .seven), (kVK_ANSI_8, .eight), (kVK_ANSI_9, .nine), (kVK_ANSI_0, .zero),
        (kVK_ANSI_T, .t), (kVK_ANSI_U, .u), (kVK_ANSI_I, .i), (kVK_ANSI_O, .o), (kVK_ANSI_P, .p),
        (kVK_ANSI_F, .f), (kVK_ANSI_H, .h), (kVK_ANSI_J, .j), (kVK_ANSI_K, .k), (kVK_ANSI_L, .l),
        (kVK_ANSI_Semicolon, .semicolon), (kVK_ANSI_Grave, .grave),
        (kVK_ANSI_C, .c), (kVK_ANSI_V, .v), (kVK_ANSI_B, .b), (kVK_ANSI_N, .n), (kVK_ANSI_M, .m),
        (kVK_ANSI_Comma, .comma), (kVK_ANSI_Period, .dot), (kVK_ANSI_Slash, .slash),

        (kVK_UpArrow   , .upArrow   ),
        (kVK_RightArrow, .rightArrow),
        (kVK_DownArrow , .downArrow ),
        (kVK_LeftArrow , .leftArrow ),
    ].map { (UInt16($0), $1) })
    private static let fly: Set<Key> = [.space, .w, .a, .s, .d, .q, .e]
    private static let modalOnly: Set<Key> = [.x, .y, .z, .esc, .enter]

    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var routed: Set<Key> = []   // 按下時被 Router 吃掉的鍵，按住的重複和放開也一起吃

    private init() {
        monitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .leftMouseDown, .rightMouseDown, .scrollWheel]
        ) { event in
            Input.s.handle(event)   // local monitor 在 main thread 上呼叫
        }
    }

    // 回傳 nil = 吃掉，不往下傳。
    private func handle(_ event: NSEvent) -> NSEvent? {
        switch event.type {
        case .leftMouseDown, .rightMouseDown:
            // 只在 G / R 中吃掉：左鍵確認、右鍵取消，不然 Viewport 會把它當成點選。
            guard Editor.s.modal else { return event }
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
            if let key = Self.keys[event.keyCode], routed.remove(key) != nil { return nil }
            guard let key = Self.keys[event.keyCode], held.contains(key) else { return event }
            held.remove(key)
            if key == .space { scroll = .zero }
            return nil

        case .keyDown:
            guard let key = Self.keys[event.keyCode], !typing(event) else { return event }
            // Router 先問：有 tool 吃掉就到此為止，HandleView / FlyControls 都看不到。
            let kind = Kind.key(key, shift: event.modifierFlags.contains(.shift))
            if routed.contains(key) {   // 按下時被吃掉的鍵，重複也交給 Router（箭頭按住連續動）
                _ = Router.s.send(kind, isRepeat: true)
                return nil
            }
            if !event.isARepeat, Router.s.send(kind) {
                routed.insert(key)
                return nil
            }
            guard claims(key) else { return event }
            held.insert(key)
            // 按住不放的重複不能拿來切換（按住 X 會一直開關），但要吃掉，不然系統會「嗶」。
            if !event.isARepeat { press = Press(kind: .key(key, shift: event.modifierFlags.contains(.shift))) }
            return nil

        default:
            return event
        }
    }

    // 正在 Inspector 打字、或按著 ⌘ ⌥ ⌃（⌘Z、⌘W 之類）就不管。
    private func typing(_ event: NSEvent) -> Bool {
        if NSApp.keyWindow?.firstResponder is NSText { return true }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        return !flags.isDisjoint(with: [.command, .option, .control])
    }

    private func claims(_ key: Input.Key) -> Bool {
        if Self.fly.contains(key) { return viewportFocused }
        if Self.modalOnly.contains(key) { return Editor.s.modal }
        return key == .g || key == .r
    }
    #else
    private init() {}
    #endif
}
