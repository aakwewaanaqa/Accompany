//
//  Router+Handles.swift
//  Accompany
//

import SwiftUI

extension Router {
    /// h：選取的 path 點加上／拿掉兩根柄。
    /// 沒柄 → 沿前後鄰點的方向長出一對柄（平順曲線）；已經有柄 → 拿掉，變回角點。
    /// 只對選取 path 上的錨點有效（選到柄端點、或別種 shape 的點不動）
    func toggleHandles() {
        let ids   = anchorTool.selectionIds
        let paths = layerTool.selectedShapes.compactMap { $0 as? ShapePath }

        // 先在 mutate 外讀好：要加柄的點（含新柄位置）、要拿掉柄的點
        var adds    : [(point: UUID, back: AnchorObject, forth: AnchorObject)] = []
        var removes : [CurveAnchorObject] = []
        var seen    : Set<UUID> = []

        for path in paths {
            let cas = path.points.compactMap { $0.get() }
            guard cas.count == path.points.count else { continue }
            for (i, ca) in cas.enumerated() where ids.contains(ca.current.id) && !seen.contains(ca.id) {
                seen.insert(ca.id)
                if ca.back != nil || ca.forth != nil { removes.append(ca); continue }

                let prev = i > 0             ? cas[i - 1] : (path.closed ? cas.last  : nil)
                let next = i < cas.count - 1 ? cas[i + 1] : (path.closed ? cas.first : nil)
                guard
                    let c = ca.current.get()?.pos,
                    let h = Router.smoothHandles(prev: prev?.current.get()?.pos, current: c, next: next?.current.get()?.pos)
                else { continue }
                adds.append((ca.id, AnchorObject(h.back.raw), AnchorObject(h.forth.raw)))
            }
        }
        guard !adds.isEmpty || !removes.isEmpty else { return }

        let removedIds = Set(removes.flatMap { [$0.back?.id, $0.forth?.id].compactMap { $0 } })
        Repo.s.mutate { s in
            for add in adds {
                s.objects += [add.back, add.forth] as [any StageObject]
                guard let i = s.objects.firstIndex(where: { $0.id == add.point }),
                      var ca = s.objects[i] as? CurveAnchorObject else { continue }
                ca.back  = add.back.idh
                ca.forth = add.forth.idh
                s.objects[i] = ca
            }
            for r in removes {
                guard let i = s.objects.firstIndex(where: { $0.id == r.id }),
                      var ca = s.objects[i] as? CurveAnchorObject else { continue }
                ca.back  = nil
                ca.forth = nil
                s.objects[i] = ca
            }
            s.objects.removeAll { removedIds.contains($0.id) }   // 拿掉的柄端點不留在場景裡
        }
        anchorTool.selectionIds.subtract(removedIds)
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

extension Router {
    enum HandleAlign { case collinear, equalLength }

    /// c：兩根柄拉成共線；e：兩根柄等長。對選取的點下一次指令（拖曳時不會自動共線）。
    /// 以選取的那根柄為準、調整另一根；選的是錨點 → 共線以 forth 為準拉直 back，等長取兩根的平均。
    /// 共線時被拉直的那根長度不變。沒有兩根柄的點不動
    func alignHandles(_ align: HandleAlign) {
        let ids = anchorTool.selectionIds
        let cas = layerTool.selectedShapes.flatMap { shape -> [CurveAnchorObject] in
            switch shape {
            case let p as ShapePath:  p.points.compactMap { $0.get() }
            case let c as ShapeCurve: [c.anchorA, c.anchorB].compactMap { $0.get() }
            default:                  []
            }
        }

        // 先在 mutate 外算好每根要移動的柄的新位置
        var moves : [UUID: CVec3<Space.World>] = [:]
        var seen  : Set<UUID> = []
        for ca in cas where !seen.contains(ca.id) {
            seen.insert(ca.id)
            guard
                let b = ca.back, let f = ca.forth,
                ids.contains(ca.current.id) || ids.contains(b.id) || ids.contains(f.id),
                let c  = ca.current.get()?.pos,
                let bp = b.get()?.pos,
                let fp = f.get()?.pos,
                (bp - c).length > 1e-9, (fp - c).length > 1e-9
            else { continue }

            let backIsRef = ids.contains(b.id) && !ids.contains(f.id)   // 只選 back → 以 back 為準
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
        guard !moves.isEmpty else { return }

        Repo.s.mutate { s in
            for i in s.objects.indices {
                guard let pos = moves[s.objects[i].id], var a = s.objects[i] as? AnchorObject else { continue }
                a.pos = pos
                s.objects[i] = a
            }
        }
    }
}
