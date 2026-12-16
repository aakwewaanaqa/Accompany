//
//  StyleTool.swift
//  Accompany
//

import SwiftUI

/// 多選時的值：全部一樣 → .one；有不同 → .mixed
enum Shared<T : Equatable> : Equatable {
    case one(T)
    case mixed

    /// 空陣列（沒選東西）→ nil
    init?(_ values: [T]) {
        guard let first = values.first else { return nil }
        self = values.allSatisfy { $0 == first } ? .one(first) : .mixed
    }
}

/// 編輯選取 shape 的樣式。改哪些 shape 由 LayerTool 決定
@MainActor
@Observable
final class StyleTool : Tool {
    /// ⌥⌘C 拷貝的樣式；不走系統剪貼簿，⌘C／⌘V 照常。整個 app 共用 → 可以跨文件貼
    var copiedStyle : CArtStyle? {
        get { StyleClipboard.s.style }
        set { StyleClipboard.s.style = newValue }
    }

    var selectedStyles : [CArtStyle] {
        Router.s.layerTool.selectedShapes.compactMap { ($0 as? StyleOwner)?.style }
    }

    /// 寫回：對每個選取的 shape 套用 f，一次 mutate 寫完
    func edit(_ f: (inout CArtStyle) -> Void) {
        let ids = Router.s.layerTool.selectionIds   // 先在 mutate 外讀好
        Repo.s.mutate { stage in
            for i in stage.objects.indices where ids.contains(stage.objects[i].id) {
                guard var owner = stage.objects[i] as? StyleOwner else { continue }
                f(&owner.style)
                if let obj = owner as? any StageObject { stage.objects[i] = obj }
            }
        }
    }

    /// 開系統色盤，改的是那個 target。Mixed／None 時色盤先顯示第一個的顏色（或白）。
    /// 色盤給的是固定色，跟 light/dark 無關，所以用預設 EnvironmentValues 轉
    func openPanel(_ t: StyleWell.Target) {
        let styles = selectedStyles
        guard let first = styles.first else { return }
        let env = EnvironmentValues()
        // 色盤一直開著：每次調色都改「當下 focus 的文件」的選取（像 Illustrator），不綁打開它的那份。
        // 回呼時沒有 run → Router.s 就是 Workspace.focused
        switch t {
        case .fill:
            let initial = styles.compactMap(\.fillColor).first ?? HueCrown.white
            ColorPanel.open(initial.color) { c in Router.s.styleTool.edit { $0.fillColor = c.c(in: env) } }
        case .stroke:
            ColorPanel.open(first.strokeColor.color) { c in Router.s.styleTool.edit { $0.strokeColor = c.c(in: env) } }
        }
    }

    /// ⌥⌘C：拷貝第一個選取的樣式
    func copyStyle() { copiedStyle = selectedStyles.first }

    /// ⌥⌘V：套到所有選取的 shape
    func pasteStyle() {
        guard let style = copiedStyle else { return }
        edit { $0 = style }
    }

    /// ↑↓ 調粗細：整數跳、不低於 0（Width 欄位和 Stroke 圈圈共用）
    func nudgeWidth(_ d: Double) {
        edit { $0.strokeWidth = max(0, ($0.strokeWidth + d).rounded()) }
    }
}

extension StyleTool {
    /// 樣式視窗（獨立 macOS 視窗，⌥⌘P）。改一個值 → 全部選取的 shape 統一成它
    struct Window : View {
        @Environment(\.self) var env
        @State var target : StyleWell.Target = .fill
        var tool : StyleTool { Router.s.styleTool }

        var body : some View {
            let _ = Repo.s.dirtiness   // 別的視窗 mutate 也要跟著重畫
            let styles = tool.selectedStyles

            Form {
                if styles.isEmpty {
                    Text("沒有選取 shape").foregroundStyle(.secondary)
                } else {
                    let fill   = Shared(styles.map(\.fillColor))
                    let stroke = Shared(styles.map(\.strokeColor))
                    Section {
                        HStack(alignment: .top, spacing: 12) {
                            StyleWell(fill: fill, stroke: stroke, target: $target) { t in
                                tool.openPanel(t)
                            }
                            VStack(alignment: .leading) {
                                Text(target == .fill ? "Fill" : "Stroke")
                                if (target == .fill ? fill == .mixed : stroke == .mixed) {
                                    Text("Mixed").foregroundStyle(.secondary)
                                }
                                if target == .fill { noneButton(fill) }
                            }
                        }
                    }
                    Section("Stroke") {
                        widthRow(Shared(styles.map(\.strokeWidth)))
                    }
                }
            }
            .formStyle(.grouped)
            .frame(minWidth: 240, minHeight: 200)
        }

        /// Mixed 時欄位空白、提示字 Mixed；輸入數字 → 全部統一
        func widthRow(_ s: Shared<Double>?) -> some View {
            let value: Double? = { if case .one(let w) = s { w } else { nil } }()
            return TextField("Width", value: Binding<Double?>(
                get: { value },
                set: { w in if let w, w >= 0 { tool.edit { $0.strokeWidth = w } } }
            ), format: .number, prompt: Text("Mixed"))
            .onKeyPress(.upArrow)   { tool.nudgeWidth(+1); return .handled }
            .onKeyPress(.downArrow) { tool.nudgeWidth(-1); return .handled }
        }

        func noneButton(_ s: Shared<CColor?>?) -> some View {
            Button { tool.edit { $0.fillColor = nil } } label: {
                Image(systemName: "nosign")
            }
            .buttonStyle(.borderless)
            .foregroundStyle(s == .one(nil) ? .red : .secondary)   // 已經是 None → 亮紅
            .help("None")
        }
    }
}

/// Fill／Stroke 色塊（Illustrator／Affinity 那種）：左上實心圓 = Fill、右下圓環 = Stroke。
/// 點哪個就切到哪個（active 的疊在前面），旁邊的 picker 改的就是它
struct StyleWell : View {
    enum Target { case fill, stroke }

    let fill   : Shared<CColor?>?
    let stroke : Shared<CColor>?
    @Binding var target : Target
    let onPick : (Target) -> Void       // 雙擊開色盤（Return 走 StateTree）

    static let size   : CGFloat = 30
    static let offset : CGFloat = 7
    
    @FocusState var focusState : String?
    static let fillFocus   = "styletool.window.stylewell.fill"
    static let strokeFocus = "styletool.window.stylewell.stroke"

    var body : some View {
        ZStack {
            // 後面的先畫，active 的疊最上面
            if target == .fill { strokeRing; fillDisc } else { fillDisc; strokeRing }
        }
        .frame(width: Self.size + Self.offset * 2, height: Self.size + Self.offset * 2)
        .onKeyPress(keys: Router.s.styleKeys) { press in Router.s.forwardKey(press) }   // 實際行為在 Router 的 StateTree
        .onChange(of: focusState) { _, f in
            Router.s.focusTool.focusing = f
            // 用 Tab 移進來也算選了它
            if f == Self.fillFocus   { target = .fill }
            if f == Self.strokeFocus { target = .stroke }
        }
    }

    var fillDisc : some View {
        let c: CColor?? = { switch fill { case .one(let c): .some(c); default: nil } }()
        return Circle()
            .fill(c??.color ?? .white)
            .overlay { if case .some(nil) = c { noneSlash } }      // 全部 None → 紅斜線
            .overlay { if fill == .mixed { mixedMark } }
            .overlay(Circle().stroke(.secondary, lineWidth: 1))
            .frame(width: Self.size, height: Self.size)
            .offset(x: -Self.offset, y: -Self.offset)
            .focusable()
            .focused($focusState, equals: Self.fillFocus)
            .onTapGesture(count: 2) { target = .fill; onPick(.fill) }   // 雙擊 → 開色盤
            .onTapGesture { target = .fill; focusState = Self.fillFocus }      // 單擊 → 選它＋focus
    }

    var strokeRing : some View {
        let c: CColor? = { if case .one(let c) = stroke { c } else { nil } }()
        let ring: CGFloat = 7
        return Circle()
            .strokeBorder(c?.color ?? .white, lineWidth: ring)
            .overlay { if stroke == .mixed { mixedMark } }
            .overlay(Circle().stroke(.secondary, lineWidth: 1))                       // 外框
            .overlay(Circle().stroke(.secondary, lineWidth: 1).padding(ring))         // 內框
            .contentShape(Circle())
            .frame(width: Self.size, height: Self.size)
            .offset(x: Self.offset, y: Self.offset)
            .focusable()
            .focused($focusState, equals: Self.strokeFocus)
            .onTapGesture(count: 2) { target = .stroke; onPick(.stroke) }   // 雙擊 → 開色盤
            .onTapGesture { target = .stroke; focusState = Self.strokeFocus }      // 單擊 → 選它＋focus
    }

    var noneSlash : some View {
        Path { p in
            p.move(to: CGPoint(x: Self.size * 0.85, y: Self.size * 0.15))
            p.addLine(to: CGPoint(x: Self.size * 0.15, y: Self.size * 0.85))
        }
        .stroke(.red, lineWidth: 2)
    }

    var mixedMark : some View {
        Text("?").font(.caption.bold()).foregroundStyle(.secondary)
    }
}

/// ⌥⌘C 拷貝的樣式存在這：不屬於任何一份文件
@MainActor
@Observable
final class StyleClipboard {
    static let s = StyleClipboard()
    var style : CArtStyle?
}

/// 系統色盤（NSColorPanel）的橋：SwiftUI 的 ColorPicker 沒辦法用程式打開，只好直接開 panel。
/// 一次只綁一個 setter；再點別的圈圈就換綁
@MainActor
final class ColorPanel : NSObject {
    static let s = ColorPanel()
    private var set : ((Color) -> Void)?

    static func open(_ initial: Color, _ set: @escaping (Color) -> Void) {
        let panel = NSColorPanel.shared
        panel.showsAlpha = true
        panel.setTarget(nil)                    // 先解綁，設初始色時才不會寫回上一個 target
        panel.color = NSColor(initial)
        s.set = set
        panel.setTarget(s)
        panel.setAction(#selector(changed(_:)))
        panel.isContinuous = true
        panel.orderFront(nil)
    }

    @objc private func changed(_ panel: NSColorPanel) {
        set?(Color(nsColor: panel.color))
    }
}
