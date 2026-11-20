import SwiftUI

struct ContentView: View {
    @State private var leaf = Leaf()
    @State private var style = LeafStyle()
    @State private var camera = Camera()
    @State private var showInspector = true
    @State private var nodes: [Node] = [
        Node(name: "圓柱 1", shape: Cylinder()),
        Node(name: "圓柱 2", transform: Transform(position: [60, 0, -30]), shape: Cylinder(radius: 12, height: 70, color: Color(hex: 0x7CB8E8))),
    ]
    @State private var selection: Node.ID?

    var body: some View {
        // 左 Hierarchy、中 Viewport、右 Inspector。
        NavigationSplitView {
            Hierarchy(nodes: nodes, selection: $selection)
                .navigationSplitViewColumnWidth(min: 160, ideal: 200)
        } detail: {
            Viewport(camera: camera, nodes: nodes, selection: $selection, background: style.background)
                .modifier(modalTransform)
                .modifier(FlyControls(camera: $camera))
                .ignoresSafeArea()
        }
        .inspector(isPresented: $showInspector) {
            Form {
                // 有選東西就顯示它，沒選就是 Scene（像 Keynote 點空白處選到投影片）。
                if let id = selection, nodes.find(id) != nil {
                    NodeInspector(node: binding(for: id))
                } else {
                    SceneInspector(camera: $camera, leaf: $leaf, style: $style)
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

    // 選到東西才能按 G / R。取消的話 ModalTransform 自己會還原。
    private var modalTransform: ModalTransform {
        let id = selection.flatMap { nodes.find($0) != nil ? $0 : nil }
        return ModalTransform(
            camera: camera,
            world: id.flatMap { nodes.world(of: $0) },
            transform: id.map { binding(for: $0).transform })
    }

    // Node 是 struct，沒辦法拿 reference，只好用 id 現找：讀的時候 find，寫的時候 update。
    private func binding(for id: Node.ID) -> Binding<Node> {
        Binding(
            get: { nodes.find(id)! },
            set: { new in nodes.update(id) { $0 = new } })
    }
}

#Preview {
    ContentView()
}
