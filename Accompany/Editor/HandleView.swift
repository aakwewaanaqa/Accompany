//
//  HandleView.swift
//  Accompany
//

import SwiftUI
import simd

// Unity Handles 函式裡那段 switch (Event.current.type)：
//   Repaint → draw，MouseDown → distance 最近又夠近就抓住，MouseDrag → drag 回報，MouseUp → 放開。
// 每種 handle 只寫數學（Handle3），連 G 的鎖軸也是；手勢、選取放這裡，所有點共用。
// 跟 ModalTransform 一樣是 modifier：要包住 Viewport 才收得到它的滑鼠。
//   點 handle          選它（⇧ 加選／取消）；按住拖，選到的點一起動
//   點空白拖一個框      框選（⇧ 加選）；只點一下沒拖就是清空
//   G / S / R          選到的點移動 / 縮放 / 繞視線轉；左鍵 / Enter 確認，Esc / 右鍵 取消
//     X / Y / Z        鎖在 World 的那一軸；⇧X / ⇧Y / ⇧Z 排除那一軸（R 只能鎖軸）。再按一次解除
//     選到錨點時它的把手跟著一起變換（ctx.walk 的 in / out）；中心是選到的點的「主人」（把手的主人是錨點）的平均，
//     所以只選一個錨點按 S 是把手繞著它縮放，只選一根把手按 S 是只改長度
//     S S / R R        再按一次：中心換成選到的把手，它不動，錨點和另一根把手繞著它轉 / 縮放（從把手那頭甩整個角）。
//                      選到的錨點照舊。再按一次切回來
//   W / A / D / Q / E  走選取（Pickwalk）：W 回到錨點、A / D 前一個／下一個錨點、Q / E 到 in / out；⇧ 加選。
//                      按住 Space 時是飛行，不走
// 選取是 Editor.shared.points，G 要動誰、畫哪個橘色都看它。新位置整批交給 onMove，寫回哪裡由呼叫的人決定。
struct HandleView<H: Handle3>: ViewModifier where H.Value == Vec3 {
    var handle : H
    var camera : Camera
    var items  : [HandleItem]                    // World 位置
    var lines  : [(Vec3, Vec3)] = []             // World，ctx.line 畫的線，在點的下面
    var walks  : [PointRef: [Walk: PointRef]] = [:]   // ctx.walk / ctx.chain 記的關係
    var onMove : ([PointRef: Vec3]) -> Void
    var hitRadius: Double = 8

    // 一次移動：哪些點、各自原本在哪。每一幀都從 start 重算，不累加；取消就整批寫回 start。
    private enum Mode { case drag(hot: PointRef), grab, scale, rotate }   // hot：滑鼠按住的那個，像 Unity 的 hotControl
    private struct Session {
        var mode      : Mode
        var constraint = AxisConstraint.free
        var start     : [PointRef: Vec3]
        var mouse     : CGPoint     // 開始時的滑鼠
        var center    : Vec3        // 主人的平均：G 的平面、S / R 的中心、導引線都穿過它
        var lastAngle : Double = 0  // R：上一次滑鼠繞中心的角度
        var angle     : Double = 0  // R：累積的角度（處理過 ±π 的跳動）
        var moving    : Set<PointRef> = []           // S / R 要動的點；start 裡其他的點（swing 用的）留在原地
        var swing     : [PointRef: PointRef] = [:]   // S S / R R：錨點、另一根把手 → 繞哪根選到的把手
        var swingCenter = Vec3.zero                   // 那些把手的平均，滑鼠繞它
        var swinging  = false                         // S S / R R 中
        var pivot     : Vec3 { swinging && !swing.isEmpty ? swingCenter : center }
        var isModal   : Bool { if case .drag = mode { false } else { true } }
    }
    private struct Marquee { var from: CGPoint; var to: CGPoint }

    @State private var session: Session?
    @State private var marquee: Marquee?
    @State private var pressed = false    // DragGesture 沒有 onBegan，用它認出第一次 onChanged
    @State private var mouse: CGPoint?    // 沒按著時的滑鼠，給 G 用
    @State private var size = CGSize.zero

    private var editor : Editor { .shared }
    private var enabled: Bool { editor.persona == .path }   // 不是 PathPersona 時什麼都不做，點擊照常給 Viewport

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
            .onChange(of: Input.shared.press) { if let p = $1 { run(p.kind) } }
    }

    // MARK: 點、拖、框

    private func press(_ p: CGPoint) {
        guard enabled, session == nil else { return }
        guard let id = pick(p) else {
            marquee = Marquee(from: p, to: p)
            return
        }
        if Input.shared.shift {
            editor.points.formSymmetricDifference([id])
            guard editor.points.contains(id) else { return }   // ⇧ 點掉的不拖
        } else if !editor.points.contains(id) {
            editor.points = [id]                               // 點已選的不清掉，才能一起拖
        }
        session = makeSession(.drag(hot: id), p)
    }

    // 手上那個照 handle 的規則拖，其他選到的點跟著平移一樣的量。
    private func drag(_ s: Session, _ hot: PointRef, to p: CGPoint) {
        guard let a = s.start[hot], let b = handle.drag(a, from: s.mouse, to: p, camera, .free) else { return }
        onMove(s.start.mapValues { $0 + (b - a) })
    }

    private func select(in m: Marquee) {
        let rect = CGRect(x: min(m.from.x, m.to.x), y: min(m.from.y, m.to.y),
                          width: abs(m.to.x - m.from.x), height: abs(m.to.y - m.from.y))
        let inside = items.filter { screen($0.value).map(rect.contains) ?? false }.map(\.id)
        if Input.shared.shift { editor.points.formUnion(inside) }
        else { editor.points = Set(inside) }
    }

    // 好幾個疊在一起時挑最近的，跟 Unity 的 nearestControl 一樣。
    private func pick(_ mouse: CGPoint) -> PointRef? {
        items.map { ($0.id, handle.distance(mouse, camera, $0.value)) }
            .filter { $0.1 <= hitRadius }
            .min { $0.1 < $1.1 }?.0
    }

    // 要動的點 = 選到的 + 選到的錨點底下的把手；中心 = 選到的點各自的主人，去重後取平均。
    private func makeSession(_ mode: Mode, _ mouse: CGPoint) -> Session {
        let value = Dictionary(items.map { ($0.id, $0.value) }, uniquingKeysWith: { a, _ in a })
        let moving = editor.points.union(editor.points.flatMap { p in [Walk.in, .out].compactMap { walks[p]?[$0] } })
        let owners = Set(editor.points.map { walks[$0]?[.up] ?? $0 }).compactMap { value[$0] }
        let center = owners.reduce(Vec3.zero, +) / Double(max(owners.count, 1))
        // 選到的把手 h、它的錨點 a：S S / R R 時 a 和 a 的另一根把手繞 h。
        var swing: [PointRef: PointRef] = [:]
        for h in editor.points {
            guard let a = walks[h]?[.up], !editor.points.contains(a) else { continue }
            swing[a] = h
            for o in [Walk.in, .out].compactMap({ walks[a]?[$0] }) where o != h && !editor.points.contains(o) { swing[o] = h }
        }
        let pivots = Set(swing.values).compactMap { value[$0] }
        // G 和拖曳整批平移 start，swing 的點只在 S / R 才放進來，免得跟著動。
        let swings = switch mode { case .scale, .rotate: true; default: false }
        let start = value.filter { moving.contains($0.key) || (swings && swing[$0.key] != nil) }
        var s = Session(mode: mode, start: start, mouse: mouse, center: center, moving: moving, swing: swing,
                        swingCenter: pivots.reduce(Vec3.zero, +) / Double(max(pivots.count, 1)))
        if let o = screen(center) { s.lastAngle = atan2(mouse.y - o.y, mouse.x - o.x) }
        return s
    }

    // MARK: G / S / R

    private func begin(_ mode: Mode) {
        guard enabled, session == nil, !editor.points.isEmpty, !Input.shared.held.contains(.space), let mouse else { return }
        session = makeSession(mode, mouse)
        editor.modal = true
    }

    private func end(confirmed: Bool) {
        guard let s = session, s.isModal else { return }
        if !confirmed { onMove(s.start) }
        session = nil
        editor.modal = false
    }

    // S S / R R：同一個模式裡再按一次，中心在「錨點」和「選到的把手」之間切換。
    private func toggleIndividual(_ mode: Mode) {
        guard var s = session else { return }
        switch (s.mode, mode) {
        case (.scale, .scale), (.rotate, .rotate): break
        default: return
        }
        s.swinging.toggle()
        if let o = screen(s.pivot), let mouse { s.lastAngle = atan2(mouse.y - o.y, mouse.x - o.x) }   // 中心換了，角度從這裡接著算
        session = s
        update()
    }

    // S / R 的每個點繞哪裡：平常繞中心；S S / R R 時錨點和另一根把手繞選到的把手，選到的把手不動。
    private func around(_ s: Session, _ f: (Vec3, Vec3) -> Vec3) -> [PointRef: Vec3] {
        Dictionary(uniqueKeysWithValues: s.start.map { p, v in
            if s.swinging, let h = s.swing[p], let c = s.start[h] { return (p, f(c, v)) }
            if s.swinging, s.swing.values.contains(p) { return (p, v) }
            return (p, s.moving.contains(p) ? f(s.center, v) : v)
        })
    }

    // 再按同一個鍵就解除。
    private func constrain(_ c: AxisConstraint) {
        guard var s = session, s.isModal else { return }
        if case .rotate = s.mode, case .plane = c { return }
        s.constraint = s.constraint == c ? .free : c
        session = s
        update()
    }

    private func update() {
        guard var s = session, s.isModal, let mouse else { return }
        switch s.mode {
        case .drag: return
        // 把中心當成 handle 拖，拖出來的位移套到每個點。
        case .grab:
            guard let c = handle.drag(s.center, from: s.mouse, to: mouse, camera, s.constraint) else { return }
            onMove(s.start.mapValues { $0 + (c - s.center) })
        // 滑鼠離中心的距離 / 開始時的距離 = 倍率（Blender 一樣）。鎖軸只縮那一軸，排除就是那一軸不縮。
        case .scale:
            guard let o = screen(s.pivot) else { return }
            let d0 = hypot(s.mouse.x - o.x, s.mouse.y - o.y)
            guard d0 > 1 else { return }
            let k = hypot(mouse.x - o.x, mouse.y - o.y) / d0
            let f: Vec3 = switch s.constraint {
            case .free: Vec3(repeating: k)
            case .axis(let i): Vec3(repeating: 1) + Vec3.axis(i) * (k - 1)
            case .plane(let i): Vec3(repeating: k) - Vec3.axis(i) * (k - 1)
            }
            onMove(around(s) { c, v in c + (v - c) * f })
        // 跟 ModalTransform 的 R 同一套：滑鼠繞中心轉了多少，點就繞軸轉多少。沒鎖軸是視線。
        case .rotate:
            guard let o = screen(s.pivot) else { return }
            let a = atan2(mouse.y - o.y, mouse.x - o.x)
            var d = a - s.lastAngle
            if d > .pi { d -= 2 * .pi }
            if d < -.pi { d += 2 * .pi }
            s.angle += d
            s.lastAngle = a
            session = s
            let axis: Vec3 = if case .axis(let i) = s.constraint { .axis(i) } else { -camera.forward.raw }
            // 右手定則：軸朝向相機時，正角度在畫面上是逆時針；螢幕 y 朝下，atan2 的正方向剛好是順時針。
            let towardViewer = camera.view.transformDirection(axis).z > 0
            let q = Quat.angleAxis(Degree(degree: (towardViewer ? -s.angle : s.angle) / .pi * 180), axis)
            onMove(around(s) { c, v in c + q * (v - c) })
        }
    }

    // Input 收到的按下。G 只在沒進行中時開始，其他只在 G 進行中才有意義。
    private func run(_ kind: Input.Kind) {
        let modal = session?.isModal == true
        switch kind {
        case .key(.g, shift: false) where !modal: begin(.grab)
        case .key(.s, shift: false) where !modal: begin(.scale)
        case .key(.r, shift: false) where !modal: begin(.rotate)
        case .key(.s, shift: false) where modal: toggleIndividual(.scale)
        case .key(.r, shift: false) where modal: toggleIndividual(.rotate)
        case .key(.w, let shift) where !modal: walk(.up,   extend: shift)
        case .key(.a, let shift) where !modal: walk(.prev, extend: shift)
        case .key(.d, let shift) where !modal: walk(.next, extend: shift)
        case .key(.q, let shift) where !modal: walk(.in,   extend: shift)
        case .key(.e, let shift) where !modal: walk(.out,  extend: shift)
        case .key(.x, let shift) where modal: constrain(shift ? .plane(0) : .axis(0))
        case .key(.y, let shift) where modal: constrain(shift ? .plane(1) : .axis(1))
        case .key(.z, let shift) where modal: constrain(shift ? .plane(2) : .axis(2))
        case .key(.enter, _), .leftMouse:     end(confirmed: true)
        case .key(.esc, _), .rightMouse:      end(confirmed: false)
        default: break
        }
    }

    // 選到的每個點各走一步。把手自己走不了的（前後、另一根把手），就從它的錨點走。走不動的留在原地。
    private func walk(_ dir: Walk, extend: Bool) {
        guard enabled, session == nil, !Input.shared.held.contains(.space) else { return }
        let to = Set(editor.points.map { p in walks[p]?[dir] ?? walks[p]?[.up].flatMap { walks[$0]?[dir] } ?? p })
        if extend { editor.points.formUnion(to) } else { editor.points = to }
    }

    // MARK: 畫

    private var canvas: some View {
        Canvas { ctx, size in
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            for (a, b) in lines {
                guard let pa = screen(a), let pb = screen(b) else { continue }   // 有一端在相機後面就先不畫
                var line = Path()
                line.move(to: pa)
                line.addLine(to: pb)
                ctx.stroke(line, with: .color(.black.opacity(0.5)), lineWidth: 2.5)
                ctx.stroke(line, with: .color(.white), lineWidth: 1)
            }
            for item in items { handle.draw(ctx, camera, item.value, selected: editor.points.contains(item.id), facing: item.facing) }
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
                    guard let t = screen(s.center + Vec3.axis(i) * depth * 0.1) else { continue }
                    let d = CGPoint(x: t.x - o.x, y: t.y - o.y)
                    let n = hypot(d.x, d.y)
                    guard n > 0.001 else { continue }
                    let far = 4 * max(size.width, size.height) / n
                    var line = Path()
                    line.move(to: CGPoint(x: o.x - d.x * far, y: o.y - d.y * far))
                    line.addLine(to: CGPoint(x: o.x + d.x * far, y: o.y + d.y * far))
                    ctx.stroke(line, with: .color(Self.colors[i]), lineWidth: 1.5)
                }
                // S / R：從中心拉一條虛線到滑鼠，看得出繞著誰。
                switch s.mode {
                case .scale, .rotate:
                    if let mouse, let o = screen(s.pivot) {
                        var line = Path()
                        line.move(to: o)
                        line.addLine(to: mouse)
                        ctx.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    }
                default: break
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
}
