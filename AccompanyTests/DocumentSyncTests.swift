//
//  DocumentSyncTests.swift
//  AccompanyTests
//
//  文件 data ↔ Repo：開檔載入、改了才寫回、移動相機不算修改
//  每個測試自己建一個 Repo，不碰全域 Repo.s
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("存檔：DocumentSync（文件 data ↔ Repo）")
struct DocumentSyncTests {

    func sampleData() throws -> Data {
        try Stage.encoder().encode(StageCodableTests.sampleStage())
    }

    @Test("空 data = 新文件：載入預設 Stage（Grid＋Axis）")
    func loadEmptyIsNewDocument() throws {
        let repo = Repo()
        try DocumentSync(repo: repo).load(Data())
        // 每次 Stage() 的 UUID 都是新的，所以比 kind 不比整個物件
        let kinds = repo.getStage().objects.compactMap(StageKinds.kind(of:))
        #expect(kinds == Stage().objects.compactMap(StageKinds.kind(of:)))
        #expect(kinds == ["grid", "axis"])
    }

    @Test("讀進來的 data 正確載入 Repo，而且開檔不算修改")
    func loadFillsRepo() throws {
        let expected = StageCodableTests.sampleStage()     // 同一份：每次產生的 UUID 都不同
        let repo     = Repo()
        try DocumentSync(repo: repo).load(Stage.encoder().encode(expected))

        #expect(sameObjects(repo.getStage().objects, expected.objects))
        #expect(repo.getStage().prefs.worldBounds.size == expected.prefs.worldBounds.size)
        #expect(repo.revision == 0)        // revision 不動 → 不會觸發寫回、不會變成「已修改」
    }

    @Test("壞掉的 data → 丟錯，Repo 保持原狀")
    func loadBadDataThrows() throws {
        let repo   = Repo()
        let before = repo.getStage().objects
        #expect(throws: (any Error).self) {
            try DocumentSync(repo: repo).load(Data("not json".utf8))
        }
        #expect(sameObjects(repo.getStage().objects, before))
    }

    @Test("改一個 shape → revision 加一，存出來的 data 有更新")
    func mutateUpdatesData() throws {
        let repo = Repo()
        let sync = DocumentSync(repo: repo)
        try sync.load(sampleData())
        let before = try sync.save()

        let lineId = repo.getStage().objects.first { ($0 as? ShapePath)?.name == "edge" }!.id
        repo.mutate { s in
            let i = s.objects.firstIndex { $0.id == lineId }!
            var line = s.objects[i] as! ShapePath
            line.style.strokeWidth = 9
            s.objects[i] = line
        }
        #expect(repo.revision == 1)

        let after = try sync.save()
        #expect(after != before)
        let saved = try JSONDecoder().decode(Stage.self, from: after)
        let line  = saved.objects.first { $0.id == lineId } as? ShapePath
        #expect(line?.style.strokeWidth == 9)
    }

    @Test("移動相機（drawCall）會重畫，但不算修改文件")
    func drawCallDoesNotDirtyDocument() throws {
        let repo = Repo()
        try DocumentSync(repo: repo).load(sampleData())
        let dirtBefore = repo.dirtiness.state

        repo.drawCall { }
        #expect(repo.dirtiness.state == dirtBefore + 1)   // 畫面會重畫
        #expect(repo.revision == 0)                       // 文件不會被寫回
    }

    @Test("存檔 → 開到另一個 Repo，內容一樣")
    func saveThenLoadElsewhere() throws {
        let a = Repo()
        try DocumentSync(repo: a).load(sampleData())
        let data = try DocumentSync(repo: a).save()

        let b = Repo()
        try DocumentSync(repo: b).load(data)
        #expect(sameObjects(a.getStage().objects, b.getStage().objects))
    }
}
