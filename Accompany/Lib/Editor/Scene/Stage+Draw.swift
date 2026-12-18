//
//  Stage+Draw.swift
//  Accompany
//

import Foundation

/// 畫 path 的操作。純函式：只讀寫 Stage 本身（不碰 Repo、選取、相機），在 Repo.mutate 裡呼叫。
/// 選取怎麼變、點放在哪，由 Router 決定
extension Stage {

    /// 找到 id 的物件、轉成 T、改完寫回。找不到或型別不對 → 不動、回傳 false
    @discardableResult
    mutating func update<T: StageObject>(_ id: UUID, as type: T.Type, _ f: (inout T) -> Void) -> Bool {
        guard let i = objects.firstIndex(where: { $0.id == id }), var obj = objects[i] as? T else { return false }
        f(&obj)
        objects[i] = obj
        return true
    }

    /// 在 pos 加一個角點（沒有柄）。pathId 是一條沒鎖滿的 path → 接在尾端；否則新建一條。
    /// 回傳新點的 anchor id，以及新建的 path id（接上去的話是 nil）
    mutating func addPoint(_ pos: CVec3<Space.World>, to pathId: UUID?) -> (anchor: UUID, newPath: UUID?) {
        let anchor = AnchorObject(pos.raw)
        let point  = CurveAnchorObject(current: anchor.idh)
        objects += [anchor, point] as [any StageObject]

        let canExtend = pathId.flatMap { id in objects.first { $0.id == id } as? ShapePath }.map { !$0.isFull } ?? false
        if let pathId, canExtend {
            update(pathId, as: ShapePath.self) { $0.points.append(point.idh) }
            return (anchor.id, nil)
        }
        let path = ShapePath(points: [point.idh])
        objects.append(path)
        return (anchor.id, path.id)
    }

    /// 切換 path 的封閉／開放。不是 path → false
    @discardableResult
    mutating func toggleClosed(_ pathId: UUID) -> Bool {
        update(pathId, as: ShapePath.self) { $0.closed.toggle() }
    }
}
