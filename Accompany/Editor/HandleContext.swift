//
//  HandleContext.swift
//  Accompany
//

import simd

// Unity 的 OnSceneGUI 拿到的那個環境。形狀在 sceneGUI 裡對每個點呼叫 ctx.point，SceneEditor 跑兩趟：
//   收集  moves 是空的：ctx.point 記下位置給 HandleView 畫、點、框，原樣回傳
//   套用  moves 帶著拖完的新位置：ctx.point 遇到被拖的 key 就回傳新位置，形狀自己寫回去
// 形狀只碰 Model 空間，World 的換算都在這裡。
@MainActor
final class HandleContext {
    let node : Node.ID
    let world: CVec4x4<Space.Model, Space.World>
    private let moves: [PointRef: Vec3]                    // World
    private(set) var items: [HandleItem] = []                    // World
    private(set) var lines: [(Vec3, Vec3)] = []                  // World，畫在點的下面

    init(node: Node.ID, world: CVec4x4<Space.Model, Space.World>, moves: [PointRef: Vec3] = [:]) {
        self.node  = node
        self.world = world
        self.moves = moves
    }

    // Unity 的 Handles.FreeMoveHandle：給它現在的位置，拿回（可能被拖過的）位置。
    // facing 是這個點「朝哪」（Model 空間的方向），給了就畫成指向那裡的三角形，
    // 疊在一起的點才分得出誰是誰；不給就是菱形。
    func point(_ key: some Hashable, _ position: Vec3, facing: Vec3? = nil) -> Vec3 {
        let id = PointRef(node: node, key: AnyHashable(key))
        if let moved = moves[id] {
            return world.inverse.transformPoint(moved.c3(Space.World.self)).raw
        }
        let dir = facing.flatMap { simd_length($0) > 1e-9 ? world.transformDirection($0.c3(Space.Model.self)).raw : nil }
        items.append(HandleItem(id: id, value: toWorld(position), facing: dir))
        return position
    }

    // Unity 的 Handles.DrawLine：只畫，不能拖。例如控制點連回錨點的那條線。
    func line(_ a: Vec3, _ b: Vec3) {
        lines.append((toWorld(a), toWorld(b)))
    }

    private func toWorld(_ p: Vec3) -> Vec3 {
        world.transformPoint(p.c3(Space.Model.self)).raw
    }
}

// 收集那一趟記下的一個點（World）。
struct HandleItem {
    var id    : PointRef
    var value : Vec3
    var facing: Vec3?
}
