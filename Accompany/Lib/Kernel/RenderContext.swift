//
//  RenderContext.swift
//  Accompany
//

import SwiftUI

/// 畫這一幀需要、而且這一幀內不會變的東西。每幀在 Canvas 最上面組一次。
/// 規則：selection 之類的編輯狀態不要放進來。
struct RenderContext {
    var ctx    : GraphicsContext?
    var camera : Camera              = Camera()
    var size   : CVec2<Space.Canvas> = CVec2(raw: [0, 0])
    var env    : EnvironmentValues   { ctx?.environment ?? EnvironmentValues() }
    var focus  : CVec3<Space.World>  = [0, 0, 0].cv3()   // orbit target；這個深度的東西 = 不淡化

    func siseon(_ world: CVec3<Space.World>) -> Siseon {
        let view = camera.view(world)
        let clip = camera.clip(view)
        let proj = camera.proj(clip)
        return Siseon(
            world : world,
            view  : view,
            clip  : clip,
            proj  : proj,
            canv  : proj?.toCanvas(size)
        )
    }
    
    func trySiseon(_ world: CVec3<Space.World>?) -> Siseon? {
        guard let world else { return nil }
        
        let view = camera.view(world)
        let clip = camera.clip(view)
        let proj = camera.proj(clip)
        return Siseon(
            world : world,
            view  : view,
            clip  : clip,
            proj  : proj,
            canv  : proj?.toCanvas(size)
        )
    }

    /// 越遠越淡：焦點那層 = 1，兩倍遠 = 0.5，最淡到 minFade，比焦點近的不會超過 1
    func fade(_ s: Siseon, minFade: Double = 0.25) -> Double {
        guard case let depth = s.depth, depth > 0,
              case let ref   = siseon(focus).depth, ref > 0
        else { return 1 }
        return min(max(ref / depth, minFade), 1)
    }

    func color(_ c: Color)    -> CColor    { c.c(in: env) }
    func style(_ s: ArtStyle) -> CArtStyle { s.resolve(in: env) }
}
