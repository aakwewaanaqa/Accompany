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
        let line  = ShapeLine(name: "edge",
                              anchorA: p0.id.idh(AnchorObject.self),
                              anchorB: p1.id.idh(AnchorObject.self),
                              style: filled)
        let curve = ShapeCurve(editorHidden: true, name: "arc",
                               anchorA: c0.id.idh(CurveAnchorObject.self),
                               anchorB: c1.id.idh(CurveAnchorObject.self),
                               style: CArtStyle(HueCrown.blue, nil, 0.75))   // fill = nil 也要留得住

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

        return [p0, p1, h0, h1, c0, c1, line, curve, grid, axis, camera, path]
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
        let line = Self.sampleObjects().first { $0 is ShapeLine }!
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(TaggedObject(line))) as? [String: Any]
        #expect(json?["kind"] as? String == "line")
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
