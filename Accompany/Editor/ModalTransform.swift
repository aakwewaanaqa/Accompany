//
//  ModalTransform.swift
//  Accompany
//

import SwiftUI
import simd

// Blender 的 G / R：按下去就進入「跟著滑鼠走」的模式，不用按住、也不用握把。
//   G / R          自由移動（平行螢幕）/ 繞視線轉
//   X / Y / Z      鎖在那一軸；再按一次解除
//   ⇧X / ⇧Y / ⇧Z   只用於 G：排除那一軸，在另外兩軸的平面上移動
//   左鍵 / Enter 確認，Esc / 右鍵 取消（回到按 G 之前）
// 軸用 parent 的 X Y Z（Blender 的 Global），鎖 X 就只會改到 position.x。
struct ModalTransform: ViewModifier {
    var camera: Camera
    var world: CVec4x4<Space.Model, Space.World>?   // 選到的 Node 的 world；沒選就是 nil
    var transform: Binding<Transform>?

    enum Mode { case grab, rotate }

    private struct Session {
        var mode       : Mode
        var constraint = AxisConstraint.free
        var start      : Transform
        var origin     : Vec3       // 開始時 Node 原點的 World 位置
        var toParent   : Vec4x4     // World → parent，把 World 的位移、軸換回 Transform 用的空間
        var mouseStart : CGPoint
        var lastAngle  : Double = 0 // 旋轉：上一次滑鼠繞中心的角度
        var angle      : Double = 0 // 累積的角度（處理過 ±π 的跳動）
    }

    @State private var session: Session?
    @State private var mouse: CGPoint?   // Canvas 中心為原點，跟 camera.project 同一套
    @State private var size = CGSize.zero

    private static let colors: [Color] = [.red, .green, .blue]
    private static let axisNames = ["X", "Y", "Z"]

    func body(content: Content) -> some View {
        content
            .onContinuousHover { phase in
                if case .active(let p) = phase {
                    mouse = CGPoint(x: p.x - size.width / 2, y: p.y - size.height / 2)
                    update()
                }
            }
            .onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
            .overlay { guides.allowsHitTesting(false) }
            .overlay(alignment: .bottomLeading) { status }
            .onChange(of: Input.shared.press) { if let p = $1 { run(p.kind) } }
    }

    // MARK: 開始、結束

    private func begin(_ mode: Mode) {
        guard session == nil, let world, let transform, let mouse else { return }
        let origin = world.transformPoint([0, 0, 0].toCVec3()).raw
        let parentWorld = world.raw * transform.wrappedValue.toParentMtrx.inverse
        var s = Session(mode: mode, start: transform.wrappedValue, origin: origin,
                        toParent: parentWorld.inverse, mouseStart: mouse)
        if let o = screen(origin) { s.lastAngle = atan2(mouse.y - o.y, mouse.x - o.x) }
        session = s
        Editor.shared.modal = true
    }

    private func end(confirmed: Bool) {
        guard let session else { return }
        if !confirmed { transform?.wrappedValue = session.start }
        self.session = nil
        Editor.shared.modal = false
    }

    // 再按同一個鍵就解除（Blender 是 Global → Local → 解除，我們沒有 Local）。
    private func constrain(_ c: AxisConstraint) {
        guard var s = session else { return }
        if s.mode == .rotate, case .plane = c { return }
        s.constraint = s.constraint == c ? .free : c
        session = s
        update()
    }

    // MARK: 跟著滑鼠算

    private func update() {
        guard var s = session, let mouse, let transform else { return }
        var t = s.start
        switch s.mode {
        case .grab:
            guard let delta = grabDelta(s, mouse) else { return }
            t.position += delta
        case .rotate:
            guard let o = screen(s.origin) else { return }
            let a = atan2(mouse.y - o.y, mouse.x - o.x)
            var d = a - s.lastAngle
            if d > .pi { d -= 2 * .pi }
            if d < -.pi { d += 2 * .pi }
            s.angle += d
            s.lastAngle = a
            session = s

            // 沒鎖軸就繞視線（朝向自己的那個方向）轉。
            let axisWorld = rotationAxis(s.constraint)
            // 右手定則：軸朝向相機時，正角度在畫面上是逆時針；螢幕 y 朝下，atan2 的正方向剛好是順時針。
            let towardViewer = camera.view.transformDirection(axisWorld).z > 0
            let radians = towardViewer ? -s.angle : s.angle
            let axis = simd_normalize(s.toParent.transformDirection(axisWorld))
            // 左乘：繞 parent 的軸轉。
            t.rotation = Quat.angleAxis(Degree(degree: radians / .pi * 180), axis) * s.start.rotation
        }
        transform.wrappedValue = t
    }

    // 從相機射一條線穿過滑鼠，打到一個「穿過起點」的平面，兩次打到的點相減就是位移。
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
            normal = axisWorld(i, s)
        case .axis(let i):
            let a = axisWorld(i, s)
            let n = forward - a * forward.dot(a)        // forward 去掉沿著軸的部分
            guard simd_length(n) > 1e-6 else { return nil }   // 軸正對著相機，拉不動
            normal = simd_normalize(n)
        }
        guard let p0 = hit(s.mouseStart, s.origin, normal),
              let p1 = hit(mouse, s.origin, normal)
        else { return nil }

        var d = s.toParent.transformDirection(p1 - p0)   // World 的位移換成 parent 的
        switch s.constraint {
        case .free: break
        case .plane(let i): d[i] = 0
        case .axis(let i): d = Vec3.zero.replacing(with: d, where: Self.mask(i))
        }
        return d
    }

    private static func mask(_ i: Int) -> SIMDMask<SIMD3<Int64>> {
        var m = SIMDMask<SIMD3<Int64>>(repeating: false)
        m[i] = true
        return m
    }

    // project 的反過來：螢幕上的點 → World 的方向（View space 的 (x, −y, −focal) 換成 World）。
    private func ray(_ p: CGPoint) -> Vec3 {
        camera.forward.raw + camera.right.raw * (p.x / camera.focal) - camera.up.raw * (p.y / camera.focal)
    }

    // 射線 o + t·d 跟「穿過 p0、法線 n」的平面的交點；平行或打在相機後面就是 nil。
    private func hit(_ p: CGPoint, _ p0: Vec3, _ n: Vec3) -> Vec3? {
        let o = camera.pos.raw, d = ray(p)
        let denom = d.dot(n)
        guard abs(denom) > 1e-9 else { return nil }
        let t = (p0 - o).dot(n) / denom
        return t > 0 ? o + d * t : nil
    }

    private func axisWorld(_ i: Int, _ s: Session) -> Vec3 {
        var e = Vec3.zero
        e[i] = 1
        return simd_normalize(s.toParent.inverse.transformDirection(e))
    }

    private func rotationAxis(_ c: AxisConstraint) -> Vec3 {
        guard let s = session else { return .zero }
        if case .axis(let i) = c { return axisWorld(i, s) }
        return -camera.forward.raw
    }

    private func screen(_ p: Vec3) -> CGPoint? {
        let v = camera.toView(p.c3(Space.World.self))
        return -v.z > camera.near ? camera.project(v) : nil
    }

    // MARK: 畫面提示

    // 鎖軸時畫一條穿過起點的長線（Blender 也是這樣），鎖平面就畫另外兩軸。
    private var guides: some View {
        Canvas { ctx, size in
            guard let s = session, let o = screen(s.origin) else { return }
            ctx.translateBy(x: size.width / 2, y: size.height / 2)
            let axes: [Int]
            switch s.constraint {
            case .free: axes = []
            case .axis(let i): axes = [i]
            case .plane(let i): axes = [(i + 1) % 3, (i + 2) % 3]
            }
            for i in axes {
                // 在螢幕上沿著軸的方向往兩邊拉到畫面外。
                let depth = -camera.toView(s.origin.c3()).z
                guard let t = screen(s.origin + axisWorld(i, s) * depth * 0.1) else { continue }
                let d = CGPoint(x: t.x - o.x, y: t.y - o.y)
                let n = hypot(d.x, d.y)
                guard n > 0.001 else { continue }
                let far = 4 * max(size.width, size.height) / n
                var line = Path()
                line.move(to: CGPoint(x: o.x - d.x * far, y: o.y - d.y * far))
                line.addLine(to: CGPoint(x: o.x + d.x * far, y: o.y + d.y * far))
                ctx.stroke(line, with: .color(Self.colors[i]), lineWidth: 1.5)
            }
            // 旋轉時從中心拉一條虛線到滑鼠，看得出繞著誰轉。
            if s.mode == .rotate, let mouse {
                var line = Path()
                line.move(to: o)
                line.addLine(to: mouse)
                ctx.stroke(line, with: .color(.white), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
        }
    }

    @ViewBuilder
    private var status: some View {
        if let s = session, let t = transform?.wrappedValue {
            let name = s.mode == .grab ? "移動" : "旋轉"
            let lock: String = switch s.constraint {
            case .free: s.mode == .grab ? "自由" : "視線"
            case .axis(let i): "\(Self.axisNames[i]) 軸"
            case .plane(let i): "排除 \(Self.axisNames[i])"
            }
            let value: String = s.mode == .grab
                ? String(format: "Δ %.1f, %.1f, %.1f", t.position.x - s.start.position.x,
                         t.position.y - s.start.position.y, t.position.z - s.start.position.z)
                : String(format: "%.0f°", s.angle / .pi * 180)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(name) · \(lock) · \(value)").monospacedDigit()
                Text("X Y Z 鎖軸 · ⇧ 鎖平面 · 左鍵/Enter 確認 · Esc/右鍵 取消")
                    .foregroundStyle(.secondary)
            }
            .font(.callout)
            .padding(8)
            .background(.regularMaterial, in: .rect(cornerRadius: 6))
            .padding(12)
        }
    }

    // MARK: 鍵盤、滑鼠

    // Input 收到的按下。G / R 要有東西可動（transform 不是 nil）才開始，其他只在進行中才有意義。
    private func run(_ kind: Input.Kind) {
        let active = session != nil
        switch kind {
        case .key(.g, _) where !active && transform != nil: begin(.grab)
        case .key(.r, _) where !active && transform != nil: begin(.rotate)
        case .key(.x, let shift) where active: constrain(shift ? .plane(0) : .axis(0))
        case .key(.y, let shift) where active: constrain(shift ? .plane(1) : .axis(1))
        case .key(.z, let shift) where active: constrain(shift ? .plane(2) : .axis(2))
        case .key(.enter, _), .leftMouse: end(confirmed: true)    // end 自己會看有沒有在進行
        case .key(.esc, _), .rightMouse:  end(confirmed: false)
        default: break
        }
    }
}
