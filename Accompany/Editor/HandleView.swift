//
//  HandleView.swift
//  Accompany
//

import SwiftUI
import simd

// Unity Handles 函式裡那段 switch (Event.current.type)：
//   Repaint → draw，MouseDown → distance 最近又夠近就抓住，MouseDrag → drag 回報，MouseUp → 放開。
// 每種 handle 只寫數學（Handle3）；手勢、選取、G / R 放這裡，所有點共用。
// 跟 ModalTransform 一樣是 modifier：要包住 Viewport 才收得到它的滑鼠。
//   點 handle          選它（⇧ 加選／取消）；按住拖，選到的點一起動
//   點空白拖一個框      框選（⇧ 加選）；只點一下沒拖就是清空
//   G                  選到的點平行螢幕移動；左鍵 / Enter 確認，Esc / 右鍵 取消
//     X / Y / Z        鎖在 World 的那一軸；⇧X / ⇧Y / ⇧Z 排除那一軸。再按一次解除
// 選取存在外面（selected），G 要動誰、畫哪個橘色都看它。新位置整批交給 onMove，寫回哪裡由呼叫的人決定。
struct HandleView<H: Handle3, ID: Hashable>: ViewModifier where H.Value == Vec3 {
    var handle : H
    var camera : Camera
    var enabled: Bool                          // 不是 PathPersona 時什麼都不做，點擊照常給 Viewport
    var items  : [(id: ID, value: Vec3)]       // World 位置
    @Binding var selected: Set<ID>
    var onMove : ([ID: Vec3]) -> Void
    var hitRadius: Double = 8

    // 一次移動：哪些點、各自原本在哪。每一幀都從 start 重算，不累加；取消就整批寫回 start。
    private enum Mode { case drag(hot: ID), grab }   // hot：滑鼠按住的那個，像 Unity 的 hotControl
    enum Constraint: Equatable { case free, axis(Int), plane(Int) }   // plane(i)：排除第 i 軸
    private struct Session {
        var mode      : Mode
        var constraint = Constraint.free
        var start     : [ID: Vec3]
        var mouse     : CGPoint     // 開始時的滑鼠
        var center    : Vec3        // 選到的點的平均，平面和導引線都穿過它
        var isModal   : Bool { if case .drag = mode { false } else { true } }
    }
    private struct Marquee { var from: CGPoint; var to: CGPoint }

    @State private var session: Session?
    @State private var marquee: Marquee?
    @State private var pressed = false    // DragGesture 沒有 onBegan，用它認出第一次 onChanged
    @State private var mouse: CGPoint?    // 沒按著時的滑鼠，給 G / R 用
    @State private var size = CGSize.zero
    @State private var live = false       // 有點可以動；monitor 只看得到 @State

    func body(content: Content) -> some View {
        content
            .overlay { canvas.allowsHitTesting(false) }
            // simultaneous：enabled 是 false 時 Viewport 原本的點選照常運作。
            .simultaneousGesture(DragGesture(minimumDistance: 0)
                .onChanged { g in
                    if !pressed {
                        pressed = true
                        press(centered(g.startLocation))
                    }
                    let p = centered(g.location)
                    if let s = session, case .drag(let hot) = s.mode { drag(s, hot, to: p) }
                    marquee?.to = p
                }
                .onEnded { _ in
                    pressed = false
                    if session?.isModal == false { session = nil }
                    if let marquee { select(in: marquee) }
                    marquee = nil
                })
            .onContinuousHover { phase in
                if case .active(let p) = phase {
                    mouse = centered(p)
                    if session?.isModal == true { update() }
                }
            }
            .onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
            .onChange(of: enabled && !selected.isEmpty, initial: true) { live = $1 }
            .onChange(of: command) { if let command { run(command.key) } }
            #if os(macOS)
            .onAppear    { installMonitor() }
            .onDisappear { removeMonitor() }
            #endif
    }

    // MARK: 點、拖、框

    private func press(_ p: CGPoint) {
        guard enabled, session == nil else { return }
        let shift = NSEvent.modifierFlags.contains(.shift)
        guard let id = pick(p) else {
            marquee = Marquee(from: p, to: p)
            return
        }
        if shift {
            selected.formSymmetricDifference([id])
            guard selected.contains(id) else { return }     // ⇧ 點掉的不拖
        } else if !selected.contains(id) {
            selected = [id]                                 // 點已選的不清掉，才能一起拖
        }
        session = makeSession(.drag(hot: id), p)
    }

    // 手上那個照 handle 的規則拖，其他選到的點跟著平移一樣的量。
    private func drag(_ s: Session, _ hot: ID, to p: CGPoint) {
        guard let a = s.start[hot] else { return }
        let d = handle.drag(a, from: s.mouse, to: p, camera) - a
        onMove(s.start.mapValues { $0 + d })
    }

    private func select(in m: Marquee) {
        let rect = CGRect(x: min(m.from.x, m.to.x), y: min(m.from.y, m.to.y),
                          width: abs(m.to.x - m.from.x), height: abs(m.to.y - m.from.y))
        let inside = items.filter { screen($0.value).map(rect.contains) ?? false }.map(\.id)
        if NSEvent.modifierFlags.contains(.shift) { selected.formUnion(inside) }
        else { selected = Set(inside) }
    }

    // 好幾個疊在一起時挑最近的，跟 Unity 的 nearestControl 一樣。
    private func pick(_ mouse: CGPoint) -> ID? {
        items.map { ($0.id, handle.distance(mouse, camera, $0.value)) }
            .filter { $0.1 <= hitRadius }
            .min { $0.1 < $1.1 }?.0
    }

    private func makeSession(_ mode: Mode, _ mouse: CGPoint) -> Session {
        let start = Dictionary(items.filter { selected.contains($0.id) }.map { ($0.id, $0.value) },
                               uniquingKeysWith: { a, _ in a })
        let center = start.values.reduce(Vec3.zero, +) / Double(max(start.count, 1))
        return Session(mode: mode, start: start, mouse: mouse, center: center)
    }

    // MARK: G

    private func begin(_ mode: Mode) {
        guard enabled, session == nil, !selected.isEmpty, let mouse else { return }
        session = makeSession(mode, mouse)
    }

    private func end(confirmed: Bool) {
        guard let s = session, s.isModal else { return }
        if !confirmed { onMove(s.start) }
        session = nil
    }

    // 再按同一個鍵就解除。
    private func constrain(_ c: Constraint) {
        guard var s = session, s.isModal else { return }
        s.constraint = s.constraint == c ? .free : c
        session = s
        update()
    }

    private func update() {
        guard let s = session, s.isModal, let mouse, let d = grabDelta(s, mouse) else { return }
        onMove(s.start.mapValues { $0 + d })
    }

    // 跟 ModalTransform 的 grabDelta 一樣，只是軸直接用 World 的（點本來就是 World 位置）。
    //   自由：平面面向相機
    //   排除 i 軸：平面的法線就是 i 軸
    //   鎖 i 軸：挑一個包含 i 軸、又最面向相機的平面，打到之後只留 i 軸的分量
    private func grabDelta(_ s: Session, _ mouse: CGPoint) -> Vec3? {
        let forward = camera.forward.raw
        let normal: Vec3
        switch s.constraint {
        case .free:
            normal = forward
        case .plane(let i):
            normal = Self.axis(i)
        case .axis(let i):
            let a = Self.axis(i)
            let n = forward - a * forward.dot(a)              // forward 去掉沿著軸的部分
            guard simd_length(n) > 1e-6 else { return nil }   // 軸正對著相機，拉不動
            normal = n
        }
        let plane = Plane(origin: s.center, normal: normal)
        guard let a = camera.ray(s.mouse).intersect(plane),
              let b = camera.ray(mouse).intersect(plane) else { return nil }
        var d = b - a
        switch s.constraint {
        case .free: break
        case .plane(let i): d[i] = 0
        case .axis(let i): d = Self.axis(i) * d[i]
        }
        return d
    }

    private static func axis(_ i: Int) -> Vec3 {
        var e = Vec3.zero
        e[i] = 1
        return e
    }

    // MARK: 畫

    private var canvas: some View {
        Canvas { ctx, size in
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            for item in items { handle.draw(ctx, camera, item.value, selected: selected.contains(item.id)) }
            if let m = marquee {
                let rect = Path(CGRect(x: min(m.from.x, m.to.x), y: min(m.from.y, m.to.y),
                                       width: abs(m.to.x - m.from.x), height: abs(m.to.y - m.from.y)))
                ctx.fill(rect, with: .color(.white.opacity(0.08)))
                ctx.stroke(rect, with: .color(.white), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            // 鎖軸時畫一條穿過中心的長線，鎖平面就畫另外兩軸。
            if let s = session, s.isModal, let o = screen(s.center) {
                let axes: [Int] = switch s.constraint {
                case .free: []
                case .axis(let i): [i]
                case .plane(let i): [(i + 1) % 3, (i + 2) % 3]
                }
                let depth = -camera.toView(s.center.c3(Space.World.self)).z
                for i in axes {
                    guard let t = screen(s.center + Self.axis(i) * depth * 0.1) else { continue }
                    let d = CGPoint(x: t.x - o.x, y: t.y - o.y)
                    let n = hypot(d.x, d.y)
                    guard n > 0.001 else { continue }
                    let far = 4 * max(size.width, size.height) / n
                    var line = Path()
                    line.move(to: CGPoint(x: o.x - d.x * far, y: o.y - d.y * far))
                    line.addLine(to: CGPoint(x: o.x + d.x * far, y: o.y + d.y * far))
                    ctx.stroke(line, with: .color(Self.colors[i]), lineWidth: 1.5)
                }
            }
        }
    }

    private static var colors: [Color] { [.red, .green, .blue] }

    private func screen(_ p: Vec3) -> CGPoint? {
        camera.project(camera.toView(p.c3(Space.World.self)))
    }

    // 左上角原點 → 畫面中心原點，跟 camera.project 同一套。
    private func centered(_ p: CGPoint) -> CGPoint {
        CGPoint(x: p.x - size.width / 2, y: p.y - size.height / 2)
    }

    // MARK: 鍵盤、滑鼠

    // 跟 ModalTransform 同一招：monitor 抓到的是 onAppear 那一刻的 self，只有 @State 是活的。
    // 所以 monitor 只把指令丟進 @State，真正的處理交給 onChange。
    private enum Key: Equatable { case grab, constrain(Constraint), confirm, cancel }
    private struct Command: Equatable { let id = UUID(); var key: Key }
    @State private var command: Command?

    private func run(_ key: Key) {
        switch key {
        case .grab:    begin(.grab)
        case .constrain(let c): constrain(c)
        case .confirm: end(confirmed: true)
        case .cancel:  end(confirmed: false)
        }
    }

    #if os(macOS)
    @State private var monitor: Any?

    private static var G: UInt16 { 5 }
    private static var X: UInt16 { 7 }
    private static var Y: UInt16 { 16 }
    private static var Z: UInt16 { 6 }
    private static var esc: UInt16 { 53 }
    private static var enter: UInt16 { 36 }
    private static var keypadEnter: UInt16 { 76 }

    private func installMonitor() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { event in
            let modal = session?.isModal == true
            switch event.type {
            case .leftMouseDown where modal:
                command = Command(key: .confirm)
                return nil   // 吃掉，不然會變成點選
            case .rightMouseDown where modal:
                command = Command(key: .cancel)
                return nil
            case .keyDown:
                guard let key = key(for: event, modal: modal) else { return event }
                if !event.isARepeat { command = Command(key: key) }
                return nil
            default:
                return event
            }
        }
    }

    private func key(for event: NSEvent, modal: Bool) -> Key? {
        if NSApp.keyWindow?.firstResponder is NSText { return nil }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if !flags.isDisjoint(with: [.command, .option, .control]) { return nil }
        let shift = flags.contains(.shift)
        switch event.keyCode {
        case Self.G where live && !modal && !shift: return .grab
        case Self.X where modal: return .constrain(shift ? .plane(0) : .axis(0))
        case Self.Y where modal: return .constrain(shift ? .plane(1) : .axis(1))
        case Self.Z where modal: return .constrain(shift ? .plane(2) : .axis(2))
        case Self.esc where modal: return .cancel
        case Self.enter where modal, Self.keypadEnter where modal: return .confirm
        default: return nil
        }
    }

    private func removeMonitor() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
    #endif
}
