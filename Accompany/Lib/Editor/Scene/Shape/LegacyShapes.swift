//
//  LegacyShapes.swift
//  Accompany
//

import Foundation

// 舊檔用的型別：讀進來後 Stage.migrateLegacy 會換成鎖兩點的 ShapePath，不會再畫、再產生、再存檔。
// 欄位名稱要跟舊版一模一樣，舊檔才讀得進來。

/// 舊的線段：兩個端點直接指向 anchor
struct ShapeLine     : StageObject {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "new line"
    var anchorA      : IdH<AnchorObject>
    var anchorB      : IdH<AnchorObject>
    var style        : CArtStyle = CArtStyle()
}

/// 舊的兩點曲線：兩個 curve anchor（含柄）
struct ShapeCurve    : StageObject {
    var id           : UUID   = UUID()
    var editorHidden : Bool   = false
    var name         : String = "new curve"
    var anchorA      : IdH<CurveAnchorObject>
    var anchorB      : IdH<CurveAnchorObject>
    var style        : CArtStyle = CArtStyle()
}
