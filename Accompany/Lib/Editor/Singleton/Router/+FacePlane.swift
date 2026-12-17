//
//  Router+FacePlane.swift
//  Accompany
//

import SwiftUI
import simd

extension Router {
    /// f：相機轉成正對選取點的共同平面（直接跳過去，距離不變）。
    /// 之後 g 自由拖曳、a 加點都在「垂直於視線」的平面上 → 都會留在這個平面裡。
    /// 選了點 → 用選取的點；沒選點 → 用選取 shape 的所有點
    func faceSelection() {
        let points = facePoints
        guard !points.isEmpty, let trans = Router.facing(points, camera: canvasTool.camera) else { return }
        Repo.s.drawCall { self.canvasTool.camera.trans = trans }
    }

    var facePoints : [CVec3<Space.World>] {
        let selected = anchorTool.selectionIds.compactMap { IdH<AnchorObject>(id: $0).get()?.pos }
        if !selected.isEmpty { return selected }
        return layerTool.selectedShapes
            .compactMap { $0 as? AnchorRenderable }
            .flatMap { $0.anchors.compactMap { $0.get()?.pos } }
    }

    /// 正對 points 共同平面的相機位置和方向。平面有兩面：選跟目前相機同一側的那面，畫面才不會翻到背面。
    /// 平面定不出來（少於 3 點、共線）→ 不轉角度，只讓中心落在視線上
    static func facing(_ points: [CVec3<Space.World>], camera: Camera) -> Transform? {
        guard !points.isEmpty else { return nil }
        let center = points.reduce(Vec3.zero) { $0 + $1.raw } / Double(points.count)
        let dist   = max(simd_length(camera.pos.raw - center), camera.near + 1)

        guard var n = planeNormal(points) else {
            return Transform(pos: center - camera.forward.raw * dist, rot: camera.rot)
        }
        if simd_dot(camera.pos.raw - center, n) < 0 { n = -n }
        let pos = center + n * dist

        // 往正上／正下看時，世界的上方跟視線平行 → 改用相機自己的方向當上方，畫面才不會亂轉
        let ups = [Vec3(0, 1, 0), camera.up.raw, camera.forward.raw]
        let up  = ups.first { abs(simd_dot(simd_normalize($0), n)) < 0.99 } ?? Vec3(0, 0, 1)
        return Transform(pos: pos, rot: Quat.lookAt(pos, center, up))
    }

    /// 最貼近 points 的平面法線（最小平方，單位長度）。少於 3 點或全部共線 → nil
    static func planeNormal(_ points: [CVec3<Space.World>]) -> Vec3? {
        guard points.count >= 3 else { return nil }
        let center = points.reduce(Vec3.zero) { $0 + $1.raw } / Double(points.count)
        let ds     = points.map { $0.raw - center }

        // 共線判斷：最遠的點定一條線，其他點離這條線都很近 → 定不出平面
        guard let far = ds.max(by: { simd_length($0) < simd_length($1) }), simd_length(far) > 1e-9 else { return nil }
        let u = simd_normalize(far)
        guard let side = ds.max(by: { simd_length(simd_cross($0, u)) < simd_length(simd_cross($1, u)) }),
              simd_length(simd_cross(side, u)) > 1e-6 * simd_length(far)
        else { return nil }

        // 初始猜測：兩個方向的外積（3 點時就是精確答案）
        var n = simd_normalize(simd_cross(u, side))
        guard points.count > 3 else { return n }

        // 最小平方：共變異矩陣最小特徵值的特徵向量 = (trace·I − M) 最大特徵值的特徵向量 → power iteration
        var m = simd_double3x3()
        for d in ds { m += simd_double3x3(columns: (d * d.x, d * d.y, d * d.z)) }
        let trace = m[0, 0] + m[1, 1] + m[2, 2]
        let a = simd_double3x3(diagonal: Vec3(repeating: trace)) - m
        for _ in 0..<64 {
            let next = a * n
            guard simd_length(next) > 1e-12 else { break }
            n = simd_normalize(next)
        }
        return n
    }
}
