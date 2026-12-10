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
final class StyleTool : Tool {
    var selectedStyles : [CArtStyle] {
        Router.s.layerTool.selectedShapes.compactMap { ($0 as? StyleOwner)?.style }
    }
}

extension StyleTool {
    /// 樣式視窗（獨立 macOS 視窗，⌘⌥S）。第 1 步：唯讀
    struct Window : View {
        var tool : StyleTool { Router.s.styleTool }

        var body : some View {
            let _ = Repo.s.dirtiness   // 別的視窗 mutate 也要跟著重畫
            let styles = tool.selectedStyles

            Form {
                if styles.isEmpty {
                    Text("沒有選取 shape").foregroundStyle(.secondary)
                } else {
                    Text("已選 \(styles.count) 個 shape").foregroundStyle(.secondary)
                    Section("Stroke") {
                        LabeledContent("Color") { swatch(Shared(styles.map { Optional($0.strokeColor) })) }
                        LabeledContent("Width") { width(Shared(styles.map(\.strokeWidth))) }
                    }
                    Section("Fill") {
                        LabeledContent("Color") { swatch(Shared(styles.map(\.fillColor))) }
                    }
                }
            }
            .formStyle(.grouped)
            .frame(minWidth: 240, minHeight: 200)
        }

        @ViewBuilder
        func swatch(_ s: Shared<CColor?>?) -> some View {
            switch s {
            case .one(let c?):
                RoundedRectangle(cornerRadius: 3)
                    .fill(c.color)
                    .overlay(RoundedRectangle(cornerRadius: 3).stroke(.secondary))
                    .frame(width: 32, height: 16)
            case .one(nil):
                Text("None").foregroundStyle(.secondary)
            case .mixed:
                Text("Mixed").foregroundStyle(.secondary)
            case nil:
                EmptyView()
            }
        }

        @ViewBuilder
        func width(_ s: Shared<Double>?) -> some View {
            switch s {
            case .one(let w): Text(w, format: .number.precision(.fractionLength(0...2))).monospacedDigit()
            case .mixed:      Text("Mixed").foregroundStyle(.secondary)
            case nil:         EmptyView()
            }
        }
    }
}
