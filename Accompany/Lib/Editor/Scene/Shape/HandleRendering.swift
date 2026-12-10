//
//  Handle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

enum HandleRendering {
    static let handleStyle                  = ArtStyle()   // .primary：淺色模式黑、深色模式白
    static let selectedHandleStyle          = ArtStyle(fillColor: Color(nsColor: .controlAccentColor))
    static let diamondHandleSize   : Double = 15
    static let tipHandleRadius     : Double = 4     // 曲線柄端點的小圓點
}

extension Path {
    mutating func drawDiamondHandle(_ center: CVec2<Space.Canvas>) -> Void {
        let size  = HandleRendering.diamondHandleSize
        let top   = center - [0, (size / 2)].cv2()
        let bot   = center + [0, (size / 2)].cv2()
        let left  = center - [(size / 2), 0].cv2()
        let right = center + [(size / 2), 0].cv2()
        
        self.move(to: top.cg)
        self.addLine(to: right.cg)
        self.addLine(to: bot.cg)
        self.addLine(to: left.cg)
        self.closeSubpath()
    }
}

extension GraphicsContext {
    /// 落地線：從 anchor 垂直往下到 y = 0 的虛線，地面那端畫一個小點。
    /// 先畫這個再畫 handle，handle 才會蓋在上面。
    func drawDropLine(_ s: Siseon, _ rc: RenderContext, _ color: Color) {
        guard abs(s.world.y) > 0.001,                       // 已經在地上就不用畫
              let top    = s.canv,
              let ground = rc.siseon(s.world.set(y: 0)).canv // 地面點在相機後面就不畫
        else { return }

        let c = color.opacity(0.5 * rc.fade(s))
        let line = Path { p in
            p.move(to: top.cg)
            p.addLine(to: ground.cg)
        }
        stroke(line, with: .color(c), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

        let r   = 2.5
        let dot = Path(ellipseIn: CGRect(x: ground.x - r, y: ground.y - r, width: r * 2, height: r * 2))
        fill(dot, with: .color(c))
    }
}
