//
//  ArtStyle.swift
//  Accompany
//

import SwiftUI

/// 語意上的樣式（跟系統主題走），給編輯器 UI 用：handle、選取框、格線。
/// 畫之前用 resolve(in:) 變成 CArtStyle；使用者作品的顏色請直接存 CArtStyle。
struct ArtStyle {
    var strokeColor : Color  = .primary
    var fillColor   : Color  = .clear
    var strokeWidth : Double = 1

    func resolve(in env: EnvironmentValues) -> CArtStyle {
        CArtStyle(strokeColor.c(in: env), fillColor.c(in: env), strokeWidth)
    }
}
