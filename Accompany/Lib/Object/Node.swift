//
//  Node.swift
//  Accompany
//

import Foundation
import simd

// Unity 的 Transform，但沒有 scale：尺寸交給物件自己的參數（radius、height…）。
// position 是在 parent 的空間裡，跟 localPosition 一樣。


// Unity 的 GameObject：名字 + Transform + 一個可有可無的形狀 + 子物件。
// 是 struct（值型別），改它要從根用 id 找下去。
struct Node: Identifiable {
    let id = UUID()
    var name      : String
    var transform = Transform()
    var shape     : (any SceneObject)?
    var children  : [Node] = []

    // 走訪整棵樹，world = parent · local（Unity 的 localToWorldMatrix）。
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

// 值型別的樹：用 id 一路往下找。
extension Array<Node> {
    func find(_ id: Node.ID) -> Node? {
        for node in self {
            if node.id == id { return node }
            if let hit = node.children.find(id) { return hit }
        }
        return nil
    }

    func world(of id: Node.ID) -> CVec4x4<Space.Model, Space.World>? {
        flatMap { $0.flatten() }.first { $0.node.id == id }?.world
    }

    mutating func update(_ id: Node.ID, _ body: (inout Node) -> Void) {
        for i in indices {
            if self[i].id == id { body(&self[i]); return }
            self[i].children.update(id, body)
        }
    }
}
