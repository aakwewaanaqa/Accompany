import SwiftUI

struct SceneEditor: View {
    @State private var scene = CScene(nodes: [
        Node(name: "圓柱 1", shape: Cylinder()),
        Node(name: "圓柱 2", transform: Transform(position: [60, 0, -30]), shape: Cylinder(radius: 12, height: 70, color: Color(hex: 0x7CB8E8))),
        Node(name: "路徑 1", transform: Transform(position: [0, 20, 40]), shape: Path3Obj()),
        Node(name: "扭花", transform: Transform(position: [-40, 40, 20]),
             shape: Path3Obj(path: .twistedFlower(),
                             material: StyleMaterial(style: Style(strokeWidth: 1.5, fill: [1, 0.55, 0.7, 1].toCColor())))),
    ])
    // 以下是 Editor 自己的狀態，不屬於場景。
    @State private var showInspector = true
    @State private var selection: Set<Node.ID> = []   // 兩個 persona 共用
    @State private var persona = Persona.object
    @State private var points: Set<PointRef> = []     // PathPersona 選到的點，可以跨物件

    var body: some View {
        // 左 Hierarchy、中 Viewport、右 Inspector。
        NavigationSplitView {
            SceneHierarchy(nodes: $scene.nodes, selection: $selection)
                .navigationSplitViewColumnWidth(min: 160, ideal: 200)
        } detail: {
            Viewport(camera: scene.camera, nodes: scene.nodes, selection: $selection,
                     picksObjects: persona == .object, background: scene.background)
                .modifier(HandleView(handle: PointHandle(), camera: scene.camera, enabled: persona == .path,
                                     items: pathPoints, selected: $points, onMove: movePoints))
                .modifier(modalTransform)
                .modifier(FlyControls(camera: $scene.camera))
                // Viewport 有焦點時 Tab 切工具，搶在系統把焦點移走之前。Inspector 裡打字的 Tab 不受影響。
                .onKeyPress(.tab) {
                    persona = persona == .path ? .object : .path
                    return .handled
                }
                .ignoresSafeArea()
        }
        .inspector(isPresented: $showInspector) {
            Form {
                // 有選東西就顯示它，沒選就是 Scene（像 Keynote 點空白處選到投影片）。
                // 多選時先不顯示，之後再做「多個物件一起改」。
                if let id = single, scene.nodes.find(id) != nil {
                    NodeInspector(node: binding(for: id))
                } else {
                    SceneInspector(scene: $scene)
                }
            }
            .inspectorColumnWidth(min: 220, ideal: 260, max: 340)
        }
        // 物件從 selection 拿掉，它的點也跟著從 PathPersona 的選取拿掉。
        .onChange(of: selection) {
            points = points.filter { selection.contains($0.node) }
        }
        .toolbar {
            Picker("工具", selection: $persona) {
                Label("物件", systemImage: "cursorarrow").tag(Persona.object)
                Label("路徑", systemImage: "point.topleft.down.to.point.bottomright.curvepath").tag(Persona.path)
            }
            .pickerStyle(.segmented)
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
        selection.count == 1 ? selection.first : nil
    }

    // ObjectPersona、剛好選一個東西才能按 G / R（PathPersona 的 G 之後改成動點）。取消的話 ModalTransform 自己會還原。
    private var modalTransform: ModalTransform {
        let id = persona == .path ? nil : single.flatMap { scene.nodes.find($0) != nil ? $0 : nil }
        return ModalTransform(
            camera: scene.camera,
            world: id.flatMap { scene.nodes.world(of: $0) },
            transform: id.map { binding(for: $0).transform })
    }

    // PathPersona：selection 裡每個 Pathlike 的每個點，Model → World 交給 HandleView。
    private var pathPoints: [(id: PointRef, value: Vec3)] {
        guard persona == .path else { return [] }
        return selection.flatMap { nodeID -> [(id: PointRef, value: Vec3)] in
            guard let shape = scene.nodes.find(nodeID)?.shape as? any Pathlike,
                  let world = scene.nodes.world(of: nodeID) else { return [] }
            return shape.paths.enumerated().flatMap { p, path in
                path.cmds.enumerated().flatMap { c, cmd in
                    cmd.points.map { slot, pos in
                        (id: PointRef(node: nodeID, id: HandleID(path: p, cmd: c, slot: slot)),
                         value: world.transformPoint(pos.c3(Space.Model.self)).raw)
                    }
                }
            }
        }
    }

    private func movePoints(_ moves: [PointRef: Vec3]) {
        for (ref, pos) in moves { movePoint(ref, to: pos) }
    }

    // 拖完的 World 位置乘 inverse 回 Model，寫進那一筆指令的那一格。
    private func movePoint(_ ref: PointRef, to pos: Vec3) {
        guard let world = scene.nodes.world(of: ref.node) else { return }
        let model = world.inverse.transformPoint(pos.c3(Space.World.self)).raw
        scene.nodes.update(ref.node) { node in
            guard var shape = node.shape as? any Pathlike else { return }
            let h = ref.id
            shape.paths[h.path].cmds[h.cmd] = shape.paths[h.path].cmds[h.cmd].moving(h.slot, to: model)
            node.shape = shape as? any SceneObject
        }
    }

    // Node 是 struct，沒辦法拿 reference，只好用 id 現找：讀的時候 find，寫的時候 update。
    private func binding(for id: Node.ID) -> Binding<Node> {
        Binding(
            get: { scene.nodes.find(id)! },
            set: { new in scene.nodes.update(id) { $0 = new } })
    }
}

#Preview {
    SceneEditor()
}
