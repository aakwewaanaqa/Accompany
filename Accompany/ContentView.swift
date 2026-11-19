import SwiftUI

struct ContentView: View {
    @State private var leaf = Leaf()
    @State private var style = LeafStyle()
    @State private var showInspector = true

    var body: some View {
        LeafCanvas(leaf: $leaf, style: style)
            .ignoresSafeArea()
            .inspector(isPresented: $showInspector) {
                Form {
                    Section("莖") {
                        slider("長度", $leaf.stemLength, 0...300)
                        slider("寬度", $leaf.stemWidth, 0...40)
                    }
                    Section("葉片") {
                        slider("長度", $leaf.leafLength, 1...600)
                        slider("寬度", $leaf.leafWidth, 1...400)
                    }
                    Section("樣式") {
                        ColorPicker("填色", selection: $style.fill)
                        ColorPicker("外框", selection: $style.stroke)
                        slider("外框粗細", $style.strokeWidth, 0...20)
                        ColorPicker("背景", selection: $style.background)
                    }
                    Section {
                        Button("重設") {
                            leaf = Leaf()
                            style = LeafStyle()
                        }
                    }
                }
                .inspectorColumnWidth(min: 220, ideal: 260, max: 340)
            }
            .toolbar {
                Button {
                    showInspector.toggle()
                } label: {
                    Label("參數", systemImage: "sidebar.right")
                }
            }
    }

    private func slider(_ title: String, _ value: Binding<CGFloat>, _ range: ClosedRange<CGFloat>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title) {
                Text(value.wrappedValue, format: .number.precision(.fractionLength(0)))
                    .monospacedDigit()
            }
            Slider(value: value, in: range)
        }
    }
}

#Preview {
    ContentView()
}
