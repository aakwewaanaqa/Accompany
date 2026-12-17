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
