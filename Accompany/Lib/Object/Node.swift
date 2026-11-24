//
//  Node.swift
//  Accompany
//

import Foundation
import simd

// Unity 的 Transform，但沒有 scale：尺寸交給物件自己的參數（radius、height…）。
// position 是在 parent 的空間裡，跟 localPosition 一樣。


// Unity 的 GameObject：名字 + Transform + 一個可有可無的形狀 + 子物件。
// class：有身分，拿著參照直接改。shape 還是 struct（像 component 的序列化資料），整個換掉才算改。
@MainActor @Observable
final class Node: Identifiable {
    let id = UUID()
    var name      : String
    var transform : Transform
    var shape     : (any SceneObject)?
    var children  : [Node] { didSet { adopt() } }   // 塞進來就認爸爸
    weak var parent: Node?                          // weak：parent ↔ child 互指，不然放不掉

    init(name: String, transform: Transform = Transform(), shape: (any SceneObject)? = nil, children: [Node] = []) {
        self.name = name
        self.transform = transform
        self.shape = shape
        self.children = children
        adopt()   // init 裡 didSet 不會觸發
    }

    private func adopt() { children.forEach { $0.parent = self } }

    // Unity 的 localToWorldMatrix：world = parent.world · local，一路往上乘。
    var world: CVec4x4<Space.Model, Space.World> {
        let m = (parent?.world.raw ?? matrix_identity_double4x4) * transform.toParentMtrx
        return m.toCVec4x4(Space.Model.self, Space.World.self)
    }

    // shape 是 any SceneObject，改內容要轉出來、改、寫回去：node.edit(Path3Obj.self) { $0.path = ... }
    func edit<T: SceneObject>(_: T.Type, _ body: (inout T) -> Void) {
        guard var s = shape as? T else { return }
        body(&s)
        shape = s
    }

    // 走訪整棵樹，跟 world 同一條公式，只是由上往下一次算完（Viewport 每格都要全部）。
    // 樹裡面一路乘 raw（每層都是「自己 → parent」，型別標不出第幾層），出口才貼上 Model → World。
    func flatten(_ parent: Vec4x4 = matrix_identity_double4x4) -> [(node: Node, world: CVec4x4<Space.Model, Space.World>)] {
        let world = parent * transform.toParentMtrx
        return [(self, world.toCVec4x4(Space.Model.self, Space.World.self))] + children.flatMap { $0.flatten(world) }
    }
}

extension Node {
    // List(children:) 要 Optional：nil 代表葉節點，不顯示展開箭頭。
    var childNodes: [Node]? { children.isEmpty ? nil : children }
}

// selection 存的是 id：用 id 一路往下找。
@MainActor
extension Array<Node> {
    func find(_ id: Node.ID) -> Node? {
        for node in self {
            if node.id == id { return node }
            if let hit = node.children.find(id) { return hit }
        }
        return nil
    }
}
