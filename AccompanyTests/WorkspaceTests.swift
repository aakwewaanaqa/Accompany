//
//  WorkspaceTests.swift
//  AccompanyTests
//
//  開多文件：每份文件一個 Workspace，互不影響；Repo.s／Router.s 跟著 run 切換
//

import Testing
import Foundation
@testable import Accompany

@MainActor
@Suite("開多文件：Workspace")
struct WorkspaceTests {

    @Test("兩個 Workspace 的 Repo、Router 互不影響")
    func workspacesAreIndependent() {
        let a = Workspace()
        let b = Workspace()
        let anchor = AnchorObject([1, 2, 3])

        a.repo.mutate { $0.objects.append(anchor) }
        a.router.layerTool.selectionIds  = [anchor.id]
        a.router.anchorTool.selectionIds = [anchor.id]
        a.router.canvasTool.camera.focal = 123

        #expect(a.repo.getStage().objects.contains { $0.id == anchor.id })
        #expect(!b.repo.getStage().objects.contains { $0.id == anchor.id })
        #expect(b.repo.revision == 0)
        #expect(b.router.layerTool.selectionIds.isEmpty)
        #expect(b.router.anchorTool.selectionIds.isEmpty)
        #expect(b.router.canvasTool.camera.focal != 123)
    }

    @Test("run 期間 Repo.s／Router.s 指向那一份，跑完換回來（可巢狀）")
    func runScopesSingletons() {
        let a = Workspace()
        let b = Workspace()
        let before = Workspace.current

        a.run {
            #expect(Repo.s   === a.repo)
            #expect(Router.s === a.router)
            b.run {
                #expect(Repo.s   === b.repo)
                #expect(Router.s === b.router)
            }
            #expect(Repo.s === a.repo)          // 巢狀結束 → 回到 a
        }
        #expect(Workspace.current === before)   // 全部結束 → 回到原本的（focused）
    }

    @Test("IdH.get() 只找得到自己這份文件的物件（畫圖走的路徑）")
    func handleResolvesInOwnWorkspace() {
        let a = Workspace()
        let b = Workspace()
        let anchor = AnchorObject([4, 5, 6])
        a.repo.mutate { $0.objects.append(anchor) }
        let handle = anchor.id.idh(AnchorObject.self)

        #expect(a.run { handle.get()?.pos } == anchor.pos)
        #expect(b.run { handle.get() } == nil)
    }

    @Test("透過 Router.s／Repo.s 走的 Tool 操作，只改到 run 的那一份")
    func toolEditsStayInOwnWorkspace() throws {
        let a = Workspace()
        let b = Workspace()
        let sample = StageCodableTests.sampleStage()
        // 兩份文件內容一樣（同一份 data 開兩次）
        let data = try Stage.encoder().encode(sample)
        try DocumentSync(repo: a.repo).load(data)
        try DocumentSync(repo: b.repo).load(data)

        let lineId = sample.objects.first { ($0 as? ShapePath)?.name == "edge" }!.id
        a.router.layerTool.selectionIds = [lineId]
        b.router.layerTool.selectionIds = [lineId]

        a.run { a.router.styleTool.nudgeWidth(+5) }    // StyleTool.edit 內部用 Router.s／Repo.s

        func width(_ ws: Workspace) -> Double? {
            (ws.repo.getStage().objects.first { $0.id == lineId } as? ShapePath)?.style.strokeWidth
        }
        #expect(width(a) == 8)       // (2.5 + 5).rounded()
        #expect(width(b) == 2.5)
        #expect(a.repo.revision == 1)
        #expect(b.repo.revision == 0)
    }

    @Test("Copy Style 是整個 app 共用：A 拷貝、B 貼上")
    func copyStyleAcrossWorkspaces() throws {
        let a = Workspace()
        let b = Workspace()
        let data = try Stage.encoder().encode(StageCodableTests.sampleStage())
        try DocumentSync(repo: a.repo).load(data)
        try DocumentSync(repo: b.repo).load(data)
        let stage  = a.repo.getStage()
        let lineId  = stage.objects.first { ($0 as? ShapePath)?.name == "edge" }!.id
        let curveId = stage.objects.first { ($0 as? ShapePath)?.name == "arc"  }!.id

        let saved = StyleClipboard.s.style
        defer { StyleClipboard.s.style = saved }

        a.router.layerTool.selectionIds = [lineId]
        a.run { a.router.styleTool.copyStyle() }

        b.router.layerTool.selectionIds = [curveId]
        b.run { b.router.styleTool.pasteStyle() }

        let lineStyle  = (a.repo.getStage().objects.first { $0.id == lineId  } as? ShapePath)?.style
        let pasted     = (b.repo.getStage().objects.first { $0.id == curveId } as? ShapePath)?.style
        let untouched  = (a.repo.getStage().objects.first { $0.id == curveId } as? ShapePath)?.style
        #expect(pasted == lineStyle)
        #expect(untouched != lineStyle)       // A 的 curve 沒被改到
    }

    @Test("Router 拿的是自己這份 Repo：不包 run 也不會改到別份（例如 focused）")
    func routerUsesOwnRepo() {
        let a = Workspace()
        #expect(a.router.repo === a.repo)

        let focusedDirt = Workspace.focused.repo.dirtiness.state
        let ownDirt     = a.repo.dirtiness.state
        a.router.cameraFlyOps.first!.onTrigger()            // 不在 a.run 裡：以前會讀到 Repo.s（= focused）
        #expect(a.repo.dirtiness.state == ownDirt + 1)
        #expect(Workspace.focused.repo.dirtiness.state == focusedDirt)
    }
}
