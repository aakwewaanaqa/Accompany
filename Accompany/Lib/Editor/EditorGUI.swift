//
//  EditorGUI.swift
//  Accompany
//

import SwiftUI

// Unity 的 EditorGUILayout：Inspector 共用的小欄位。
@MainActor
enum EditorGUI {
    // CGFloat（葉子）和 Double（相機）共用同一個滑桿。
    static func slider<V: BinaryFloatingPoint>(_ title: String, _ value: Binding<V>, _ range: ClosedRange<V>) -> some View
    where V.Stride: BinaryFloatingPoint {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title) {
                Text(Double(value.wrappedValue), format: .number.precision(.fractionLength(0)))
                    .monospacedDigit()
            }
            Slider(value: value, in: range)
        }
    }

    // 綁 Degree 的 .degree，畫面直接顯示角度。
    static func angleSlider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title) {
                Text("\(value.wrappedValue, format: .number.precision(.fractionLength(0)))°")
                    .monospacedDigit()
            }
            Slider(value: value, in: range)
        }
    }

    // 跟 Unity 一樣 X Y Z 排一列，直接打數字。
    static func vector3(_ title: String, _ value: Binding<Vec3>) -> some View {
        LabeledContent(title) {
            HStack {
                TextField("X", value: value.x, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder)
                TextField("Y", value: value.y, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder)
                TextField("Z", value: value.z, format: .number.precision(.fractionLength(0...2))).textFieldStyle(.roundedBorder)
            }
            .labelsHidden()
        }
    }
}
