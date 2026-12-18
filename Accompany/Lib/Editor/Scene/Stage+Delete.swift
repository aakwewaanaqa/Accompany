//
//  Stage+Delete.swift
//  Accompany
//

import Foundation

/// 刪點、刪物件。純函式：只改 Stage 本身，在 Repo.mutate 裡呼叫。
/// 刪完只清掉「沒有其他 shape 在用」的 anchor／curve anchor（之後 Welding 共用點時不會誤刪）
extension Stage {

    /// 刪選取的點（AnchorObject id）：
    /// - path 的錨點 → 整個點拿掉（含兩根柄），前後兩段直接接起來；點刪光 → path 也刪
    /// - 鎖點數量的 path（例如線段）的錨點 → 少一點就不成形，整個 shape 刪掉
    /// - 柄端點 → 只拿掉那根柄
    /// - line／curve 的端點 → 少一點就不成形，整個 shape 刪掉
    mutating func deletePoints(_ ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        let byId = lookup

        var caUpdates    : [UUID: CurveAnchorObject] = [:]
        var pathUpdates  : [UUID: ShapePath] = [:]
        var removeShapes : Set<UUID> = []
        var candidates   : Set<UUID> = []

        /// 拿掉選到的柄；回傳這個點本身（錨點）有沒有被選到
        func dropHandles(_ ca: CurveAnchorObject) -> Bool {
            var ca = caUpdates[ca.id] ?? ca
            if let b = ca.back,  ids.contains(b.id) { ca.back  = nil; candidates.insert(b.id) }
            if let f = ca.forth, ids.contains(f.id) { ca.forth = nil; candidates.insert(f.id) }
            caUpdates[ca.id] = ca
            return ids.contains(ca.current.id)
        }

        for obj in objects {
            switch obj {
            case var path as ShapePath:
                let before = path.points.count
                path.points = path.points.filter { h in
                    guard let ca = byId[h.id] as? CurveAnchorObject else { return true }
                    guard dropHandles(ca) else { return true }
                    candidates.formUnion([ca.id, ca.current.id, ca.back?.id, ca.forth?.id].compactMap { $0 })
                    return false
                }
                let removedAny = path.points.count < before
                if path.points.isEmpty || (removedAny && path.pointLimit != nil) { removeShapes.insert(path.id) }
                else if removedAny { pathUpdates[path.id] = path }

            case let curve as ShapeCurve:
                for h in [curve.anchorA, curve.anchorB] {
                    guard let ca = byId[h.id] as? CurveAnchorObject, dropHandles(ca) else { continue }
                    removeShapes.insert(curve.id)
                }

            case let line as ShapeLine:
                if ids.contains(line.anchorA.id) || ids.contains(line.anchorB.id) { removeShapes.insert(line.id) }

            default:
                break
            }
        }

        for i in objects.indices {
            if let ca = caUpdates[objects[i].id]   { objects[i] = ca }
            if let p  = pathUpdates[objects[i].id] { objects[i] = p }
        }
        deleteShapes(removeShapes, alsoCollect: candidates)
    }

    /// 刪 shape（含 camera），順便清掉只有它在用的點
    mutating func deleteShapes(_ ids: Set<UUID>, alsoCollect extra: Set<UUID> = []) {
        let byId = lookup
        let candidates = ids
            .compactMap { byId[$0] }
            .reduce(extra) { $0.union(Stage.references(of: $1, byId)) }
        objects.removeAll { ids.contains($0.id) }

        // 還在的 shape 用到的點都留著
        let after = lookup
        let used  = objects.reduce(into: Set<UUID>()) { $0.formUnion(Stage.references(of: $1, after)) }
        objects.removeAll { candidates.contains($0.id) && !used.contains($0.id) }
    }

    private var lookup : [UUID: any StageObject] {
        Dictionary(objects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// 一個 shape 用到的所有 curve anchor 和 anchor 的 id
    static func references(of obj: any StageObject, _ byId: [UUID: any StageObject]) -> Set<UUID> {
        func curveAnchor(_ id: UUID) -> Set<UUID> {
            guard let ca = byId[id] as? CurveAnchorObject else { return [id] }
            return Set([ca.id, ca.current.id, ca.back?.id, ca.forth?.id].compactMap { $0 })
        }
        switch obj {
        case let p as ShapePath:  return p.points.reduce(into: []) { $0.formUnion(curveAnchor($1.id)) }
        case let c as ShapeCurve: return curveAnchor(c.anchorA.id).union(curveAnchor(c.anchorB.id))
        case let l as ShapeLine:  return [l.anchorA.id, l.anchorB.id]
        default:                  return []
        }
    }
}
