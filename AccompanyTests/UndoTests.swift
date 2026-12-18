//
//  UndoTests.swift
//  AccompanyTests
//
//  ⌘Z／⇧⌘Z：Repo 自己的快照疊
//

import Testing
import SwiftUI
@testable import Accompany

@MainActor
@Suite("Undo")
struct UndoTests {

    func addAnchor(_ repo: Repo, _ p: Vec3) -> AnchorObject {
        let a = AnchorObject(p)
        repo.mutate { $0.objects.append(a) }
        return a
    }

    func has(_ repo: Repo, _ id: UUID) -> Bool { repo.getStage().objects.contains { $0.id == id } }

    @Test("undo 回到上一步、redo 再回來")
    func undoRedo() {
        let repo = Repo()
        let a = addAnchor(repo, [1, 0, 0])
        let b = addAnchor(repo, [2, 0, 0])

        repo.undo()
        #expect(has(repo, a.id) && !has(repo, b.id))
        repo.undo()
        #expect(!has(repo, a.id))
        #expect(!repo.canUndo && repo.canRedo)

        repo.redo()
        #expect(has(repo, a.id) && !has(repo, b.id))
        repo.redo()
        #expect(has(repo, b.id))
        #expect(repo.canUndo && !repo.canRedo)
    }

    @Test("undo 之後有新的修改：redo 作廢")
    func newEditClearsRedo() {
        let repo = Repo()
        _ = addAnchor(repo, [1, 0, 0])
        repo.undo()
        #expect(repo.canRedo)
        _ = addAnchor(repo, [2, 0, 0])
        #expect(!repo.canRedo)
    }

    @Test("undo／redo 也算修改（revision 加一 → 文件會存檔）")
    func undoBumpsRevision() {
        let repo = Repo()
        _ = addAnchor(repo, [1, 0, 0])
        let r = repo.revision
        repo.undo()
        #expect(repo.revision == r + 1)
    }

    @Test("沒得 undo 時按了也不動")
    func emptyUndoNoop() {
        let repo = Repo()
        repo.undo(); repo.redo()
        #expect(repo.revision == 0)
    }

    @Test("群組：開著時多次 mutate 合成一步")
    func groupCoalesces() {
        let repo = Repo()
        let a = addAnchor(repo, [0, 0, 0])
        repo.beginUndoGroup()
        for x in 1...5 {
            repo.mutate { s in
                let i = s.objects.firstIndex { $0.id == a.id }!
                var o = s.objects[i] as! AnchorObject
                o.pos = [Double(x), 0, 0].cv3()
                s.objects[i] = o
            }
        }
        repo.endUndoGroup()

        repo.undo()                                          // 一次回到拖曳前
        let pos = (repo.getStage().objects.first { $0.id == a.id } as? AnchorObject)?.pos.x
        #expect(pos == 0)
        #expect(repo.canUndo)                                 // 還剩「加點」那一步
    }

    @Test("開檔不能 undo 回開檔前")
    func loadClearsHistory() {
        let repo = Repo()
        _ = addAnchor(repo, [1, 0, 0])
        repo.load(Stage())
        #expect(!repo.canUndo && !repo.canRedo)
    }

    @Test("最多 200 步")
    func limit() {
        let repo = Repo()
        for i in 0..<(Repo.undoLimit + 10) { _ = addAnchor(repo, [Double(i), 0, 0]) }
        var steps = 0
        while repo.canUndo { repo.undo(); steps += 1 }
        #expect(steps == Repo.undoLimit)
    }

    // MARK: - 跟 Router 接起來

    @Test("加點按 ⌘Z：點消失，選取也一起清掉")
    func undoPrunesSelection() throws {
        let ws = Workspace()
        var cam   = Camera()
        cam.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        ws.router.canvasTool.rc = RenderContext(camera: cam, size: CVec2(raw: [1920, 1080]), focus: [0, 0, 0].cv3())
        ws.run {
            ws.router.addPoint(at: CVec2(raw: [960, 540]))
            ws.router.undo()
        }
        #expect(!ws.repo.getStage().objects.contains { $0 is ShapePath })
        #expect(ws.router.layerTool.selectionIds.isEmpty)
        #expect(ws.router.anchorTool.selectionIds.isEmpty)
    }

    @Test("按 g 開始拖曳就開群組，回到選點模式時結束")
    func dragIsOneStep() {
        let ws = Workspace()
        let a  = AnchorObject([0, 0, 0])
        ws.repo.mutate { $0.objects.append(a) }
        ws.run {
            _ = ws.router.freeDrag()                         // 按 g
            for x in 1...3 { _ = ws.run { IdH<AnchorObject>(id: a.id).set(AnchorObject([Double(x), 0, 0])) } }
        }
        ws.repo.endUndoGroup()                               // 回到選點模式（onEnter 會做）
        ws.repo.undo()
        #expect(ws.repo.canUndo)                             // 一步 undo 就回到拖曳前，還剩「加點」
        ws.repo.undo()
        #expect(!ws.repo.canUndo)
    }

    @Test("選取 shape 不算修改（不進 undo、文件不標髒）")
    func selectionIsNotAnEdit() {
        let ws = Workspace()
        ws.run { ws.router.anchorTool.clearSelection() }
        #expect(ws.repo.revision == 0)
        #expect(!ws.repo.canUndo)
    }

    @Test("拖曳中途 ⌘Z：之後繼續拖的那段仍然合成一步，完成後一次 ⌘Z 就回去")
    func undoInMiddleOfDrag() {
        let repo = Repo()
        let a = addAnchor(repo, [0, 0, 0])                  // 步驟 1：加點
        func move(_ x: Double) {
            repo.mutate { s in s.update(a.id, as: AnchorObject.self) { $0.pos = [x, 0, 0].cv3() } }
        }
        func x() -> Double? { (repo.getStage().objects.first { $0.id == a.id } as? AnchorObject)?.pos.x }

        repo.beginUndoGroup()                               // 按 g
        move(1); move(2); move(3)
        repo.undo()                                         // 拖到一半按 ⌘Z → 回到拖曳前
        #expect(x() == 0)
        move(4); move(5); move(6)                           // 繼續拖
        repo.endUndoGroup()                                 // Return

        repo.undo()                                         // 一次就回到 ⌘Z 之後的位置（拖曳前）
        #expect(x() == 0)
        repo.undo()                                         // 再一次 → 加點之前
        #expect(!has(repo, a.id))
    }
}
