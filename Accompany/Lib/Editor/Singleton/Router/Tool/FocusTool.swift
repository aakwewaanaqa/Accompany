//
//  FocusTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/1.
//

import SwiftUI

/// 文件視窗裡哪一塊有鍵盤 focus。狀態機的條件讀 focusing；
/// 選單（⌘1／⌘0）寫 request，文件視窗看到就把自己的 @FocusState 改過去
@MainActor
@Observable
final class FocusTool {
    static let canvas = "stage.detail.canvas"
    static let layer  = "stage.sidebar.layer"

    var focusing : String? = nil
    var request  : String? = nil

    var isCanvas : Bool { focusing == Self.canvas }
}
