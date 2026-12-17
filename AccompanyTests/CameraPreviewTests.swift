//
//  CameraPreviewTests.swift
//  AccompanyTests
//
//  v：從 camera 看出去。框內的投影要等於 SVG 輸出等比縮小；進出模式、預覽中相機不動
//

import Testing
import SwiftUI
@testable import Accompany

@MainActor
@Suite("相機預覽（v）")
struct CameraPreviewTests {

    func frontCamera() -> CameraObject {
        var view   = Camera()
        view.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        view.focal = 1000
        return CameraObject(name: "front", from: view)     // 畫框 1920×1080
    }

    @Test("畫框等比縮放置中；框內投影 = SVG 座標 × scale + 框的左上角")
    func previewMatchesExport() throws {
        let cam     = frontCamera()
        let canvas  = CVec2<Space.Canvas>(raw: [960, 1080])     // 寬度只有一半 → scale 0.5
        let preview = cam.preview(in: canvas)

        #expect(preview.frame == CGRect(x: 0, y: 270, width: 960, height: 540))

        // (1, 0, 0) 在 SVG 裡是 (1060, 540)
        let p = try #require(RenderContext(camera: preview.camera, size: canvas).siseon([1, 0, 0].cv3()).canv)
        #expect(abs(p.x - (preview.frame.minX + 1060 * 0.5)) < 1e-9)
        #expect(abs(p.y - (preview.frame.minY + 540 * 0.5)) < 1e-9)
    }

    func workspace(withCamera: Bool) -> Workspace {
        let ws = Workspace()
        if withCamera { ws.repo.mutate { $0.objects.append(frontCamera()) } }
        ws.router.focusTool.focusing = "stage.detail.canvas"
        return ws
    }

    func press(_ ws: Workspace, _ key: KeyEquivalent) {
        ws.run { ws.router.stateTree.run(.inputKey(key, EventModifiers())) }
    }

    @Test("v 進入、v 離開；預覽中相機移動的鍵不作用")
    func enterAndLeave() {
        let ws = workspace(withCamera: true)
        press(ws, "v")
        #expect(ws.router.isPreviewing)

        let before = ws.router.canvasTool.camera.pos
        press(ws, "o")                                           // 平常會把編輯相機往上移
        #expect(ws.router.canvasTool.camera.pos == before)
        #expect(ws.router.isPreviewing)

        press(ws, "v")
        #expect(!ws.router.isPreviewing)
    }

    @Test("Esc 也能離開預覽")
    func escapeLeaves() {
        let ws = workspace(withCamera: true)
        press(ws, "v")
        press(ws, .escape)
        #expect(!ws.router.isPreviewing)
    }

    @Test("場景裡沒有 camera：按 v 不會進預覽")
    func noCameraNoPreview() {
        let ws = workspace(withCamera: false)
        press(ws, "v")
        #expect(!ws.router.isPreviewing)
    }
}
