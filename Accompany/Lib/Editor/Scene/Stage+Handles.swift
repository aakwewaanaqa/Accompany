//
//  Stage+Handles.swift
//  Accompany
//

import Foundation

/// c／e：兩根柄拉成共線、或改成等長
enum HandleAlign { case collinear, equalLength }

/// 柄的操作。純函式：位置從 Stage 自己查（不走 IdH.get／Repo），在 Repo.mutate 裡呼叫
extension Stage {

    /// h：paths 上、錨點在 ids 裡的點 → 沒柄就長出一對平順的柄，有柄就拿掉（柄端點也刪掉）。
    /// 回傳有沒有改到，以及被刪掉的柄端點 id（Router 用來更新選取）
    @discardableResult
    mutating func toggleHandles(points ids: Set<UUID>, in pathIds: [UUID]) -> (changed: Bool, removed: Set<UUID>) {
        let byId = Dictionary(objects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func pos(_ h: IdH<AnchorObject>?) -> CVec3<Space.World>? { h.flatMap { (byId[$0.id] as? AnchorObject)?.pos } }

        var adds    : [(point: UUID, back: AnchorObject, forth: AnchorObject)] = []
        var removes : [CurveAnchorObject] = []
        var seen    : Set<UUID> = []

        for path in pathIds.compactMap({ byId[$0] as? ShapePath }) {
            let cas = path.points.compactMap { byId[$0.id] as? CurveAnchorObject }
            guard cas.count == path.points.count else { continue }
            for (i, ca) in cas.enumerated() where ids.contains(ca.current.id) && !seen.contains(ca.id) {
                seen.insert(ca.id)
                if ca.back != nil || ca.forth != nil { removes.append(ca); continue }

                let prev = i > 0             ? cas[i - 1] : (path.closed ? cas.last  : nil)
                let next = i < cas.count - 1 ? cas[i + 1] : (path.closed ? cas.first : nil)
                guard
                    let c = pos(ca.current),
                    let h = Stage.smoothHandles(prev: pos(prev?.current), current: c, next: pos(next?.current))
                else { continue }
                adds.append((ca.id, AnchorObject(h.back.raw), AnchorObject(h.forth.raw)))
            }
        }

        let removedIds = Set(removes.flatMap { [$0.back?.id, $0.forth?.id].compactMap { $0 } })
        for add in adds {
            objects += [add.back, add.forth] as [any StageObject]
            update(add.point, as: CurveAnchorObject.self) { $0.back = add.back.idh; $0.forth = add.forth.idh }
        }
        for r in removes {
            update(r.id, as: CurveAnchorObject.self) { $0.back = nil; $0.forth = nil }
        }
        objects.removeAll { removedIds.contains($0.id) }   // 拿掉的柄端點不留在場景裡
        return (!adds.isEmpty || !removes.isEmpty, removedIds)
    }

    /// c／e：paths 上跟選取有關的點（選了錨點或任一根柄）。
    /// 以選取的那根柄為準、調整另一根；選的是錨點 → 共線以 forth 為準拉直 back，等長取兩根的平均。
    /// 共線時被拉直的那根長度不變。沒有兩根柄的點不動。回傳有沒有改到
    @discardableResult
    mutating func alignHandles(_ align: HandleAlign, selection ids: Set<UUID>, in pathIds: [UUID]) -> Bool {
        let byId = Dictionary(objects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func pos(_ h: IdH<AnchorObject>) -> CVec3<Space.World>? { (byId[h.id] as? AnchorObject)?.pos }

        let cas = pathIds
            .compactMap { byId[$0] as? ShapePath }
            .flatMap { $0.points.compactMap { byId[$0.id] as? CurveAnchorObject } }

        var moves : [UUID: CVec3<Space.World>] = [:]
        var seen  : Set<UUID> = []
        for ca in cas where !seen.contains(ca.id) {
            seen.insert(ca.id)
            guard
                let b = ca.back, let f = ca.forth,
                ids.contains(ca.current.id) || ids.contains(b.id) || ids.contains(f.id),
                let c  = pos(ca.current),
                let bp = pos(b),
                let fp = pos(f),
                (bp - c).length > 1e-9, (fp - c).length > 1e-9
            else { continue }

            let backIsRef  = ids.contains(b.id) && !ids.contains(f.id)   // 只選 back → 以 back 為準
            let anchorOnly = !ids.contains(b.id) && !ids.contains(f.id)
            switch align {
            case .collinear:
                if backIsRef { moves[f.id] = c - (bp - c).normalize * (fp - c).length }
                else         { moves[b.id] = c - (fp - c).normalize * (bp - c).length }
            case .equalLength:
                if anchorOnly {
                    let len = ((bp - c).length + (fp - c).length) / 2
                    moves[b.id] = c + (bp - c).normalize * len
                    moves[f.id] = c + (fp - c).normalize * len
                } else if backIsRef {
                    moves[f.id] = c + (fp - c).normalize * (bp - c).length
                } else {
                    moves[b.id] = c + (bp - c).normalize * (fp - c).length
                }
            }
        }
        for (id, p) in moves { update(id, as: AnchorObject.self) { $0.pos = p } }
        return !moves.isEmpty
    }

    /// 平順的一對柄（Catmull-Rom 式）：方向 = 前一點 → 後一點，長度 = 到各自鄰點距離的 1/3。
    /// 只有一個鄰點（path 頭尾）→ 沿那個方向對稱；沒有鄰點 → nil
    static func smoothHandles(
        prev    : CVec3<Space.World>?,
        current : CVec3<Space.World>,
        next    : CVec3<Space.World>?
    ) -> (back: CVec3<Space.World>, forth: CVec3<Space.World>)? {
        switch (prev, next) {
        case let (p?, n?) where (n - p).length > 1e-9:          // 前後重疊（兩點的封閉 path）→ 方向算不出來
            let dir = (n - p).normalize
            return (current - dir * ((current - p).length / 3), current + dir * ((n - current).length / 3))
        case let (p?, nil):
            let d = (current - p) / 3
            return (current - d, current + d)
        case let (nil, n?):
            let d = (n - current) / 3
            return (current - d, current + d)
        default:
            return nil
        }
    }
}

extension Stage {
    /// f 要正對的點：選了點 → 那些點的位置；沒選點 → paths 上的所有點（含柄）
    func facePoints(selection ids: Set<UUID>, paths pathIds: [UUID]) -> [CVec3<Space.World>] {
        let byId = Dictionary(objects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func pos(_ id: UUID?) -> CVec3<Space.World>? { id.flatMap { (byId[$0] as? AnchorObject)?.pos } }

        let selected = ids.compactMap { pos($0) }
        if !selected.isEmpty { return selected }
        return pathIds
            .compactMap { byId[$0] as? ShapePath }
            .flatMap { $0.points.compactMap { byId[$0.id] as? CurveAnchorObject } }
            .flatMap { [pos($0.current.id), pos($0.back?.id), pos($0.forth?.id)].compactMap { $0 } }
    }
}
