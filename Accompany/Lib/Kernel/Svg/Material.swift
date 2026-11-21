//
//  Material.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

// 幾何怎麼變成畫面 / SVG，像 Unity 的 Material：形狀是 mesh，這裡是 shader 的參數。
//   styles     由下往上疊的外觀，像 Illustrator 的外觀面板（一條路徑可以有好幾層描邊、填色）
//   tolerance  曲線攤平時，投影到螢幕上最多偏離真正的曲線幾 pt。越小越細、段數越多
protocol Material {
    var styles   : [Style]  { get }
    var tolerance: Double   { get }
}

struct ApearanceMaterial : Material {
    var styles    : [Style] = [Style()]
    var tolerance : Double  = 0.25
}

struct StyleMaterial : Material {
    var style     : Style  = Style()
    var tolerance : Double = 0.25
    var styles    : [Style] { [style] }
}
