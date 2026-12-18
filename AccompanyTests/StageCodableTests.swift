//
//  StageCodableTests.swift
//  AccompanyTests
//
//  存檔（.accompany JSON）的 round-trip 測試：encode → decode → 內容要一模一樣
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("存檔：Stage ↔ .accompany JSON")
struct StageCodableTests {

    // MARK: - 測試資料

    /// 每種 kind 至少一個，欄位盡量填「非預設值」：預設值掉了也看不出來
    static func sampleObjects() -> [any StageObject] {
        let p0 = AnchorObject([1.5, -2, 3.25])
        let p1 = AnchorObject(true, [10, 20, 30])          // editorHidden = true
        let h0 = AnchorObject([0, 5, 0])
        let h1 = AnchorObject([7, 0, -7])

        let c0 = CurveAnchorObject(current: p0.id.idh(AnchorObject.self),
                                   back: nil,
                                   forth: h0.id.idh(AnchorObject.self))
        let c1 = CurveAnchorObject(current: p1.id.idh(AnchorObject.self),
                                   back: h1.id.idh(AnchorObject.self),
                                   forth: nil)

        var filled = CArtStyle(HueCrown.red, CColor(raw: [0.1, 0.2, 0.3, 0.4]), 2.5)
        filled.curveSample = 80
        // 線段（鎖兩點、沒有柄）
        let s0 = CurveAnchorObject(current: p0.idh), s1 = CurveAnchorObject(current: p1.idh)
        let edge = ShapePath(name: "edge", points: [s0.idh, s1.idh], style: filled, pointLimit: 2)
        // 兩點曲線（鎖兩點、有柄）
        let arc  = ShapePath(editorHidden: true, name: "arc", points: [c0.idh, c1.idh],
                             style: CArtStyle(HueCrown.blue, nil, 0.75), pointLimit: 2)   // fill = nil 也要留得住

        let grid = GridShape(name: "floor", halfSize: 50, spacing: 5, majorEvery: 2,
                             style: CArtStyle(CColor(raw: [0, 0, 0, 0.3]), nil, 0.5))
        let axis = AxisShape(name: "axes", length: 42, strokeWidth: 3,
                             xColor: HueCrown.blue, yColor: HueCrown.red, zColor: HueCrown.green)

        var view   = Camera()
        view.trans = Transform(pos: [3, 4, 5], rot: Quat.lookAt([3, 4, 5], [0, 1, 0]))
        view.focal = 800
        var camera = CameraObject(name: "cam A", from: view)
        camera.width  = 640
        camera.height = 480

        let path = ShapePath(name: "zigzag",
                             points: [c0.idh, c1.idh, c0.idh],
                             closed: true,
                             style: CArtStyle(HueCrown.green, HueCrown.white, 4))

        return [p0, p1, h0, h1, c0, c1, s0, s1, edge, arc, grid, axis, camera, path]
    }

    static func sampleStage() -> Stage {
        var s = Stage()
        s.objects = sampleObjects()
        s.prefs.worldBounds = CBounds(center: [1, 2, 3], size: [40, 50, 60])
        return s
    }

    // MARK: - 工具

    func roundTrip(_ stage: Stage) throws -> (data: Data, decoded: Stage) {
        let data = try Stage.encoder().encode(stage)
        return (data, try JSONDecoder().decode(Stage.self, from: data))
    }

    // MARK: - 測試

    @Test("整份 Stage：物件、順序、prefs 都留得住")
    func stageRoundTrip() throws {
        let stage = Self.sampleStage()
        let (data, decoded) = try roundTrip(stage)

        #expect(sameObjects(stage.objects, decoded.objects))
        #expect(decoded.prefs.worldBounds.center == stage.prefs.worldBounds.center)
        #expect(decoded.prefs.worldBounds.size   == stage.prefs.worldBounds.size)
        // 再存一次要跟第一次一模一樣（存檔 → 開檔 → 存檔 不會漂移）
        #expect(try Stage.encoder().encode(decoded) == data)
    }

    @Test("新文件（預設 Stage：Grid＋Axis）")
    func defaultStageRoundTrip() throws {
        let stage = Stage()
        let (_, decoded) = try roundTrip(stage)
        #expect(sameObjects(stage.objects, decoded.objects))
    }

    @Test("測試資料涵蓋 StageKinds 裡每一種 kind")
    func samplesCoverAllKinds() {
        let covered = Set(Self.sampleObjects().compactMap(StageKinds.kind(of:)))
        let all     = Set(StageKinds.table.map(\.kind))
        // 新增 kind 卻沒加測試資料 → 這裡會失敗，提醒補上
        #expect(covered == all)
    }

    @Test("每種 kind 單獨 round-trip")
    func eachKindRoundTrip() throws {
        for obj in Self.sampleObjects() {
            let kind    = StageKinds.kind(of: obj)
            let data    = try JSONEncoder().encode(TaggedObject(obj))
            let decoded = try JSONDecoder().decode(TaggedObject.self, from: data).object
            #expect(obj.isSame(as: decoded), "kind \(kind ?? "?") round-trip 不一致")
        }
    }

    @Test("kind 標籤和物件欄位在同一層")
    func kindIsFlat() throws {
        let edge = Self.sampleObjects().first { ($0 as? ShapePath)?.name == "edge" }!
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(TaggedObject(edge))) as? [String: Any]
        #expect(json?["kind"] as? String == "path")
        #expect(json?["name"] as? String == "edge")
    }

    @Test("不認得的 kind → 開檔失敗，不是默默丟掉")
    func unknownKindThrows() {
        let json = #"{ "objects": [ { "kind": "teapot", "id": "\#(UUID().uuidString)" } ], "prefs": { "worldBounds": { "center": { "raw": [0,0,0] }, "size": { "raw": [1,1,1] } } } }"#
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Stage.self, from: Data(json.utf8))
        }
    }
}

@MainActor
@Suite("舊檔：line／curve 轉成鎖兩點的 path")
struct LegacyMigrationTests {
    @Test("讀舊檔：line → 線段 path、curve → 兩點曲線 path，id／名稱／樣式／隱藏都保留")
    func migratesLineAndCurve() throws {
        let a = AnchorObject([0, 0, 0]), b = AnchorObject([1, 0, 0]), h = AnchorObject([0.5, 1, 0])
        let c0 = CurveAnchorObject(current: a.idh, forth: h.idh), c1 = CurveAnchorObject(current: b.idh)
        let style = CArtStyle(HueCrown.red, nil, 3)
        let line  = ShapeLine(editorHidden: true, name: "old line", anchorA: a.idh, anchorB: b.idh, style: style)
        let curve = ShapeCurve(name: "old curve", anchorA: c0.idh, anchorB: c1.idh, style: style)

        var old = Stage()
        old.objects = [a, b, h, c0, c1, line, curve]         // 模擬舊版存出來的檔
        let data = try Stage.encoder().encode(old)
        #expect(String(decoding: data, as: UTF8.self).contains(#""kind" : "line""#))

        let loaded = try JSONDecoder().decode(Stage.self, from: data)
        #expect(!loaded.objects.contains { $0 is ShapeLine || $0 is ShapeCurve })

        let l = try #require(loaded.objects.first { $0.id == line.id } as? ShapePath)
        #expect(l.name == "old line" && l.editorHidden && l.style == style && l.pointLimit == 2)
        let lcas = l.points.compactMap { p in loaded.objects.first { $0.id == p.id } as? CurveAnchorObject }
        #expect(lcas.map(\.current.id) == [a.id, b.id])     // 補上的 curve anchor 指向原本的點

        let c = try #require(loaded.objects.first { $0.id == curve.id } as? ShapePath)
        #expect(c.name == "old curve" && c.pointLimit == 2)
        #expect(c.points.map(\.id) == [c0.id, c1.id])        // 沿用原本的 curve anchor（含柄）

        // 轉完再存：不會再出現舊的 kind
        let resaved = String(decoding: try Stage.encoder().encode(loaded), as: UTF8.self)
        #expect(!resaved.contains(#""kind" : "line""#) && !resaved.contains(#""kind" : "curve""#))
    }
}
