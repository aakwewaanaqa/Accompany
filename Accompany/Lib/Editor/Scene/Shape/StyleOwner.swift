//
//  StyleOwner.swift
//  Accompany
//

/// 有 CArtStyle 的 shape；StyleTool 透過它讀（之後也透過它寫）
@MainActor
protocol StyleOwner {
    var style : CArtStyle { get set }
}

extension ShapeLine  : StyleOwner {}
extension ShapeCurve : StyleOwner {}
