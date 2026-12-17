//
//  FacePlaneTests.swift
//  AccompanyTests
//
//  f：相機轉成正對選取點的共同平面
//

import Testing
import simd
@testable import Accompany

@MainActor
@Suite("正對平面（f）")
struct FacePlaneTests {

    func camera(at pos: Vec3, lookAt target: Vec3 = .zero) -> Camera {
        var c   = Camera()
        c.trans = Transform(pos: pos, rot: Quat.lookAt(pos, target))
        return c
    }

    func pts(_ vs: [Vec3]) -> [CVec3<Space.World>] { vs.map { $0.cv3() } }

    func parallel(_ a: Vec3, _ b: Vec3) -> Bool {
        abs(abs(simd_dot(simd_normalize(a), simd_normalize(b))) - 1) < 1e-9
    }

    @Test("3 點的平面法線是精確的")
    func normalOfThree() throws {
        let n = try #require(Router.planeNormal(pts([[0, 0, 0], [1, 0, 0], [0, 1, 0]])))
        #expect(parallel(n, [0, 0, 1]))
    }

    @Test("多點：最貼近的平面（斜的 x + z = 0）")
    func bestFitTilted() throws {
        let vs : [Vec3] = [[1, 0, -1], [-1, 0, 1], [0, 1, 0], [0, -1, 0], [1, 1, -1], [-2, 0.5, 2]]
        let n = try #require(Router.planeNormal(pts(vs)))
        #expect(parallel(n, [1, 0, 1]))
    }

    @Test("共線或少於 3 點：定不出平面")
    func degenerate() {
        #expect(Router.planeNormal(pts([[0, 0, 0], [1, 1, 1]])) == nil)
        #expect(Router.planeNormal(pts([[0, 0, 0], [1, 1, 1], [2, 2, 2], [-3, -3, -3]])) == nil)
    }

    @Test("轉過去：沿法線看向中心、距離不變、留在目前這一側")
    func facesFromSameSide() throws {
        let points = pts([[1, 0, 0], [-1, 0, 0], [0, 1, 0]])          // z = 0 平面，中心 (0, 1/3, 0)
        let center = Vec3(0, 1.0 / 3, 0)

        let front = camera(at: [5, 2, 8])                              // 在 +z 那側
        var c = Camera(); c.trans = try #require(Router.facing(points, camera: front))
        #expect(parallel(c.forward.raw, [0, 0, 1]))
        #expect(c.pos.z > 0)
        #expect(abs(simd_length(c.pos.raw - center) - simd_length(front.pos.raw - center)) < 1e-9)

        let back = camera(at: [5, 2, -8])                              // 在 -z 那側 → 留在 -z
        c.trans = try #require(Router.facing(points, camera: back))
        #expect(c.pos.z < 0)
    }

    @Test("水平的平面（從上面看）：方向正常，沒有 NaN")
    func horizontalPlane() throws {
        let points = pts([[0, 0, 0], [1, 0, 0], [0, 0, 1], [1, 0, 1]])
        var c = Camera(); c.trans = try #require(Router.facing(points, camera: camera(at: [3, 10, 3])))
        #expect(parallel(c.forward.raw, [0, -1, 0]))
        #expect(c.pos.y > 0)
        #expect(!c.up.raw.x.isNaN && !c.up.raw.y.isNaN && !c.up.raw.z.isNaN)
    }

    @Test("共線：不轉角度，只讓中心落在視線上")
    func collinearRecenters() throws {
        let cam = camera(at: [0, 0, 10])
        let points = pts([[2, 0, 0], [4, 0, 0]])
        var c = Camera(); c.trans = try #require(Router.facing(points, camera: cam))
        #expect(simd_length(c.forward.raw - cam.forward.raw) < 1e-9)  // 方向不變
        let toCenter = Vec3(3, 0, 0) - c.pos.raw
        #expect(parallel(toCenter, c.forward.raw))                      // 中心在視線上
    }

    @Test("轉過去之後，a 加的點會留在那個平面上")
    func addPointStaysInPlane() throws {
        // 斜的平面 x + z = 0 上的三個點
        let points = pts([[1, 0, -1], [-1, 0, 1], [0, 2, 0]])
        let ws = Workspace()
        var cam = Camera(); cam.trans = try #require(Router.facing(points, camera: camera(at: [6, 3, 2])))
        ws.router.canvasTool.rc = RenderContext(camera: cam, size: CVec2(raw: [1920, 1080]), focus: [0, 0, 0].cv3())
        ws.run { ws.router.addPoint(at: CVec2(raw: [1500, 300])) }      // 畫面邊緣

        let path = try #require(ws.repo.getStage().objects.compactMap { $0 as? ShapePath }.first)
        let p = try #require(ws.run { path.points.first?.get()?.current.get()?.pos })
        #expect(abs(p.x + p.z) < 1e-9)
    }
}
