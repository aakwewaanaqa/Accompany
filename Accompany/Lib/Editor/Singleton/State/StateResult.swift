//
//  StateResult.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

enum StateResult {
    case pop     // 處理完了，退一層就停
    case bubble  // 我不該在這，退一層並把事件交給父節點
    case stay
    case next(StateChain)
}