import SwiftUI

struct ContentView: View {
    @State private var leaf = Leaf()
    @State private var style = LeafStyle()
    @State private var camera = Camera()
    @State private var showInspector = true

    var body: some View {
        Viewport(camera: camera, objects: [GroundGrid()], background: style.background)
            .modifier(FlyControls(camera: $camera))
            .ignoresSafeArea()
            .inspector(isPresented: $showInspector) {
                Form {
                    Section("相機") {
                        angleSlider("Yaw", $camera.yaw.degree, 0...360)
                        angleSlider("Pitch", $camera.pitch.degree, -89...89)
                        slider("高度", $camera.pos.raw.y, 0...300)
                    }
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
                            camera = Camera()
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
            #if os(macOS)
            // 標題列預設有自己的底色，藏起來讓 Canvas 透上去。
            .toolbarBackground(.hidden, for: .windowToolbar)
            #endif
    }

    // CGFloat（葉子）和 Double（相機）共用同一個滑桿。
    private func slider<V: BinaryFloatingPoint>(_ title: String, _ value: Binding<V>, _ range: ClosedRange<V>) -> some View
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
    private func angleSlider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title) {
                Text("\(value.wrappedValue, format: .number.precision(.fractionLength(0)))°")
                    .monospacedDigit()
            }
            Slider(value: value, in: range)
        }
    }
}

#Preview {
    ContentView()
}
