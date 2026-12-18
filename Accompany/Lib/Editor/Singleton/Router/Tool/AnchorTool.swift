//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    var renderedHandle : [RenderedHandle] = []
    /// 選取真的變了 → selectionRevision 加一（Router.camTarget 用它判斷「重新選取過」）
    var selectionIds : Set<UUID> = [] { didSet { if oldValue != selectionIds { selectionRevision &+= 1 } } }
    private(set) var selectionRevision = 0
    var selectionSet : Set<RenderedHandle> {
        Set(renderedHandle.filter({ selectionIds.contains($0.id) }))
    }
    var selected : RenderedHandle? {
        get { selectionSet.first }
        set { selectionIds = newValue.map({ [$0.id] }) ?? [] }
    }
    var hasSelection : Bool { !selectionIds.isEmpty }
    var isSingleSelection : Bool { selectionIds.count == 1 }
    var isMultiSelection : Bool { selectionIds.count > 1  }

    func hasSelected (_ id: UUID) -> Bool {
        return selectionIds.contains(id)
    }
    
    func clearSelection() -> Void {
        selectionIds = []
        Repo.s.drawCall {}
    }
    
    func renderAnchors (_ renderables : [AnchorRenderable], _ rc: RenderContext) -> Void {
        renderedHandle = renderables.compactMap({
            $0.renderAnchors(rc)
        }).flatMap({ $0 })
    }
    
    func tap (_ p : CVec2<Space.Canvas>, _ e : EventModifiers = EventModifiers()) -> Void {
        defer { Repo.s.drawCall {} }
        
        if (e.contains(.shift)) {
            if let newSelected =
                renderedHandle
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                .map({ $0.id }) { selectionIds.insert(newSelected) }
        } else {
            if isSingleSelection {
                selected =
                renderedHandle
                .first(where: { a in
                    a.id != selected?.id && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                return
            }
            
            if isMultiSelection {
                selected =
                renderedHandle
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                return
            }
            
            selected =
            renderedHandle
            .first(where: { a in a.pos.dist(p) <= Router.s.initArgs.selectSensitivity })
        }
    }
}

extension AnchorTool {
    /// 選取點的 World 位置：直接用 id 從 stage 讀，不經過上一幀的 renderedHandle
    var selectedWorlds : [CVec3<Space.World>] {
        selectionIds.compactMap { IdH<AnchorObject>(id: $0).get()?.pos }
    }

    /// 點的編輯視窗（獨立 macOS 視窗，⌘⌥A）：列出選取 shape 的所有點，在這裡也能選。
    /// 用 macOS 原生 List selection：⌘ 點擊加減、Shift 範圍選、方向鍵移動
    struct Window : View {
        var tool : AnchorTool { Router.s.anchorTool }

        var body : some View {
            let _ = Repo.s.dirtiness   // 別的視窗 mutate 也要跟著重畫
            let shapes = Router.s.layerTool.selectedShapes
                .compactMap { $0 as? any StageShape & AnchorRenderable }
            let selection = Binding<Set<UUID>>(
                get: { tool.selectionIds },
                set: { ids in
                    tool.selectionIds = ids
                    Repo.s.drawCall {}   // 通知 viewport 重畫選取狀態
                }
            )

            VStack(alignment: .leading, spacing: 0) {
                List(selection: selection) {
                    ForEach(shapes, id: \.id) { shape in
                        let roles = shape.anchorRoles
                        Section(shape.name) {
                            ForEach(Array(shape.anchors.enumerated()), id: \.element.id) { i, a in
                                row(roles[a.id] ?? (i, nil), a.get()?.pos).tag(a.id)
                            }
                        }
                    }
                }
                .onDeleteCommand { Router.s.deleteSelectedPoints() }   // ⌫：刪選取的點（面板跟著 focus 的文件）
                Divider()
                summary.padding(8)
            }
            .frame(minWidth: 260, minHeight: 240)
        }

        /// 第幾個 path 點＋角色（◆ anchor／· back／·· forth，跟畫面上的小點一樣）；沒有 path 結構就只有序號
        func row(_ r: (index: Int, role: HandleRole?), _ p: CVec3<Space.World>?) -> some View {
            HStack {
                Text("\(r.index)").foregroundStyle(.secondary).frame(width: 20, alignment: .trailing)
                if let role = r.role {
                    Text(role.mark).frame(width: 14)
                    Text(role.label).foregroundStyle(.secondary).frame(width: 44, alignment: .leading)
                }
                if let p {
                    Text(xyz(p)).monospacedDigit()
                }
            }
        }

        /// 選了點：X／Y／Z 可以輸入（一個點 = 位置；多個點 = 中心，改了整組一起平移）。
        /// 規則見 AxisField：Return／Tab 套用、Esc／點別處放棄；一次一步 undo，值沒變不進 undo
        @ViewBuilder
        var summary : some View {
            let worlds = tool.selectedWorlds
            if worlds.isEmpty {
                Text("已選 0 個點").foregroundStyle(.secondary)
            } else {
                let c = worlds.center
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("已選 \(worlds.count) 個點")
                        Spacer()
                        Text(worlds.count == 1 ? "Position" : "Median").foregroundStyle(.secondary)
                    }
                    HStack(spacing: 8) {
                        axisField("X", 0, c.x)
                        axisField("Y", 1, c.y)
                        axisField("Z", 2, c.z)
                    }
                }
            }
        }

        func axisField(_ label: String, _ axis: Int, _ value: Double) -> some View {
            AxisField(label: label, value: value) { Router.s.moveSelection(axis: axis, to: $0) }
        }

        func xyz(_ p: CVec3<Space.World>) -> String {
            [p.x, p.y, p.z].map { String(format: "%7.2f", $0) }.joined(separator: " ")
        }
    }
}

/// 一個座標欄位。打的字先當草稿，不會邊打邊改場景：
/// - Return：套用（留在欄位裡）
/// - Tab：套用，跳到下一個欄位（Illustrator 式）
/// - Esc：放棄，恢復原本的值
/// - 用滑鼠點別處（失去 focus）：放棄，不偷偷套用
/// 打的不是數字，或跟原值差距小於顯示精度 → 當沒改
struct AxisField : View {
    let label   : String
    let value   : Double
    let onApply : (Double) -> Void

    @State private var draft = ""
    @FocusState private var focused : Bool

    var body : some View {
        HStack(spacing: 4) {
            Text(label).foregroundStyle(.secondary)
            TextField(label, text: $draft)
                .focused($focused)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .onSubmit { apply() }
                .onKeyPress(.tab)    { apply(); return .ignored }      // .ignored：讓系統照常跳下一格
                .onKeyPress(.escape) { revert(); return .handled }
                .onChange(of: focused) { _, now in if !now { revert() } }
                .onChange(of: value, initial: true) { if !focused { revert() } }   // 拖曳、undo 後跟著更新
        }
    }

    private func apply() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        if let v = Double(text), v.isFinite, abs(v - value) >= 0.0005 { onApply(v) }
        // 套用後欄位顯示新值；value 要等下一次重畫才會更新，先用輸入的值
        draft = Double(text).map(Self.format) ?? Self.format(value)
    }

    private func revert() { draft = Self.format(value) }

    static func format(_ v: Double) -> String {
        v.formatted(.number.precision(.fractionLength(0...3)).grouping(.never))
    }
}
