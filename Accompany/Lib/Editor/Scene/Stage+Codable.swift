//
//  Stage+Codable.swift
//  Accompany
//

import Foundation

/// [any StageObject] 沒辦法自動 Codable：每個物件多寫一個 "kind" 標籤（像 F# DU 的 case 名）
/// JSON 長這樣：{ "kind": "line", "id": ..., "anchorA": ..., ... }
@MainActor
enum StageKinds {
    /// 新增 StageObject 型別時要加在這裡；標籤字串一旦存過檔就別改
    static let table : [(kind: String, type: any StageObject.Type)] = [
        ("anchor",      AnchorObject.self),
        ("curveAnchor", CurveAnchorObject.self),
        ("line",        ShapeLine.self),
        ("curve",       ShapeCurve.self),
        ("path",        ShapePath.self),
        ("grid",        GridShape.self),
        ("axis",        AxisShape.self),
        ("camera",      CameraObject.self),
    ]

    static func kind(of obj: any StageObject) -> String? {
        let t = ObjectIdentifier(Swift.type(of: obj))
        return table.first { ObjectIdentifier($0.type) == t }?.kind
    }
    static func typeFor(_ kind: String) -> (any StageObject.Type)? {
        table.first { $0.kind == kind }?.type
    }
}

/// 包一層，讓 [any StageObject] 可以進出 JSON
@MainActor
struct TaggedObject : @MainActor Codable {
    var object : any StageObject

    init(_ object: any StageObject) { self.object = object }

    enum Key : String, CodingKey { case kind }

    func encode(to encoder: Encoder) throws {
        guard let kind = StageKinds.kind(of: object) else {
            throw EncodingError.invalidValue(object, .init(codingPath: encoder.codingPath,
                debugDescription: "\(type(of: object)) 沒登記在 StageKinds.table"))
        }
        var c = encoder.container(keyedBy: Key.self)
        try c.encode(kind, forKey: .kind)
        try object.encode(to: encoder)          // 同一層，欄位跟 kind 並排
    }

    init(from decoder: Decoder) throws {
        let c    = try decoder.container(keyedBy: Key.self)
        let kind = try c.decode(String.self, forKey: .kind)
        guard let t = StageKinds.typeFor(kind) else {
            throw DecodingError.dataCorruptedError(forKey: .kind, in: c, debugDescription: "不認得的 kind：\(kind)")
        }
        object = try t.init(from: decoder)
    }
}

extension Stage : @MainActor Codable {
    enum CodingKeys : String, CodingKey { case objects, prefs }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(objects.map(TaggedObject.init), forKey: .objects)
        try c.encode(prefs, forKey: .prefs)
    }

    init(from decoder: Decoder) throws {
        let c   = try decoder.container(keyedBy: CodingKeys.self)
        objects = try c.decode([TaggedObject].self, forKey: .objects).map(\.object)
        prefs   = try c.decode(EditorPrefs.self, forKey: .prefs)
    }
}

extension Stage {
    static func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    /// 暫時的測試：編碼 → 解碼 → 再編碼，兩份 JSON 一樣就代表沒掉資料
    static func roundTripCheck(_ stage: Stage) {
        do {
            let a = try encoder().encode(stage)
            let b = try encoder().encode(JSONDecoder().decode(Stage.self, from: a))
            print(String(decoding: a, as: UTF8.self))
            print(a == b ? "✅ round-trip 一致（\(a.count) bytes）" : "❌ round-trip 不一致")
        } catch {
            print("❌ round-trip 失敗：\(error)")
        }
    }
}
