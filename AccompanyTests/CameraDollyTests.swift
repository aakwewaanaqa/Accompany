//
//  CameraDollyTests.swift
//  AccompanyTests
//
//  觸控板捏合：沿視線前後移動，張開兩倍 = 到焦點的距離減半，不會穿過焦點
//

import Testing
import simd
@testable import Accompany

@MainActor
@Suite("捏合前後移動")
struct CameraDollyTests {
    /// 相機在 (0, 0, 10) 看向原點
    func camera() -> Camera {
        var cam   = Camera()
        cam.trans = Transform(pos: [0, 0, 10], rot: Quat.lookAt([0, 0, 10], [0, 0, 0]))
        return cam
    }
    let origin : CVec3<Space.World> = [0, 0, 0].cv3()

    @Test("張開兩倍：距離減半；捏合一半：距離加倍；只沿視線走")
    func scalesDistance() {
        let cam  = camera()
        let near = cam.dollied(factor: 2,   target: origin, minDist: 1).raw
        let far  = cam.dollied(factor: 0.5, target: origin, minDist: 1).raw
        #expect(simd_length(near - Vec3(0, 0, 5))  < 1e-9)
        #expect(simd_length(far  - Vec3(0, 0, 20)) < 1e-9)
    }

    @Test("往前最多停在 minDist：不會穿過焦點")
    func stopsBeforeTarget() {
        let p = camera().dollied(factor: 1000, target: origin, minDist: 3).raw
        #expect(simd_length(p - Vec3(0, 0, 3)) < 1e-9)
    }

    @Test("焦點不在正前方：照視線深度算，但只沿視線移動（不轉向焦點）")
    func offAxisTarget() {
        let p = camera().dollied(factor: 2, target: [4, 0, 0].cv3(), minDist: 1).raw
        #expect(simd_length(p - Vec3(0, 0, 5)) < 1e-9)
    }

    @Test("倍率 1 或無效值：不動")
    func noop() {
        let cam = camera()
        for f in [1.0, 0, -1, .infinity, .nan] {
            #expect(simd_length(cam.dollied(factor: f, target: origin, minDist: 1).raw - cam.pos.raw) < 1e-9)
        }
    }
}
