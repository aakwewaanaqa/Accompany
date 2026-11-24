import SwiftUI

struct SceneEditor: View {
    @State private var scene = CScene(nodes: [   // @State 裝 class：只是持有它，追蹤交給 @Observable
        Node(name: "圓柱 1", shape: Cylinder()),
        Node(name: "圓柱 2", transform: Transform(position: [60, 0, -30]), shape: Cylinder(radius: 12, height: 70, color: Color(hex: 0x7CB8E8))),
        Node(name: "路徑 1", transform: Transform(position: [0, 20, 40]), shape: Path3Obj()),
        Node(name: "扭花", transform: Transform(position: [-40, 40, 20]),
             shape: Path3Obj(path: .twistedFlower(),
                             material: StyleMaterial(style: Style(strokeWidth: 1.5, fill: [1, 0.55, 0.7, 1].toCColor())))),
    ])
    // 以下是 Editor 自己的狀態，不屬於場景。
    // selection、persona 這些在 Editor.s（全域），這裡只剩這個視窗的版面。
    @State private var showInspector = true
    @Bindable private var editor = Editor.s

    var body: some View {
        let handles = handles   // 一次 body 只跑一次 sceneGUI
        // 左 Hierarchy、中 Viewport、右 Inspector。
        NavigationSplitView {
            SceneHierarchy(nodes: Bindable(scene).nodes)
                .navigationSplitViewColumnWidth(min: 160, ideal: 200)
        } detail: {
            Viewport(camera: scene.camera, nodes: scene.nodes, background: scene.background)
                .modifier(HandleView(handle: PointHandle(), camera: scene.camera,
                                     items: handles.flatMap(\.items), lines: handles.flatMap(\.lines),
                                     walks: handles.reduce(into: [:]) { $0.merge($1.walks) { a, _ in a } },
                                     onMove: movePoints))
                .overlay { KeyboardCursorTool.Overlay(tool: Router.s.cursor) }
                .overlay { Path3Tool.Overlay(tool: Router.s.path3, cam: scene.camera) }
                .modifier(modalTransform)
                .modifier(FlyControls(camera: Bindable(scene).camera))
                // Viewport 有焦點時 Tab 切工具，搶在系統把焦點移走之前。Inspector 裡打字的 Tab 不受影響。
                .onKeyPress(.tab) {
                    editor.persona = editor.persona == .path ? .object : .path
                    return .handled
                }
                .onAppear { Router.s.scene = scene }
                // 選取變了就廣播，想知道的 tool 實作 Reciever<ObjectSelection<Node>>。
                .onChange(of: editor.selection) { _, sel in
                    Router.s.broadcast(ObjectSelection(selection: sel.compactMap(scene.nodes.find)))
                }
        }
        .inspector(isPresented: $showInspector) {
            Form {
                // 有選東西就顯示它，沒選就是 Scene（像 Keynote 點空白處選到投影片）。
                // 多選時先不顯示，之後再做「多個物件一起改」。
                if let node = single.flatMap(scene.nodes.find) {
                    NodeInspector(node: node)
                } else {
                    SceneInspector(scene: scene)
                }
            }
            .inspectorColumnWidth(min: 220, ideal: 260, max: 340)
        }
        .toolbar {
            Picker("工具", selection: $editor.persona) {
                Label("物件", systemImage: "cursorarrow").tag(Persona.object)
                Label("路徑", systemImage: "point.topleft.down.to.point.bottomright.curvepath").tag(Persona.path)
            }
            .pickerStyle(.menu)
            .help("Tab 切換")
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

    // 剛好選一個時才是它；沒選或多選都是 nil。
    private var single: Node.ID? {
        editor.selection.count == 1 ? editor.selection.first : nil
    }

    // ObjectPersona、剛好選一個東西才能按 G / R（PathPersona 的 G 之後改成動點）。取消的話 ModalTransform 自己會還原。
    private var modalTransform: ModalTransform {
        let node = editor.persona == .path ? nil : single.flatMap(scene.nodes.find)
        return ModalTransform(
            camera: scene.camera,
            world: node?.world,
            transform: node.map { Bindable($0).transform })
    }

    // PathPersona 的收集那一趟：selection 裡每個形狀跑一次 sceneGUI，記下它要的點和線（World）。
    private var handles: [HandleContext] {
        guard editor.persona == .path else { return [] }
        return editor.selection.compactMap { id in
            guard let node = scene.nodes.find(id), var shape = node.shape as? any ShapeEditor else { return nil }
            let ctx = HandleContext(node: id, world: node.world)
            shape.sceneGUI(ctx)
            return ctx
        }
    }

    // 套用那一趟：被拖到的每個物件再跑一次 sceneGUI，這次 ctx 帶著新位置，形狀自己寫回去。
    private func movePoints(_ moves: [PointRef: Vec3]) {
        for id in Set(moves.keys.map(\.node)) {
            guard let node = scene.nodes.find(id), var shape = node.shape as? any ShapeEditor else { continue }
            shape.sceneGUI(HandleContext(node: id, world: node.world, moves: moves))
            node.shape = shape
        }
    }
}

#Preview {
    SceneEditor()
}
