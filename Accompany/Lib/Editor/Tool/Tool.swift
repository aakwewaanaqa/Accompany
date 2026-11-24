//
//  Tool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//


@MainActor
protocol Tool : AnyObject {
    // isRepeat：按住不放的重複。箭頭要連續動，開關類的鍵要忽略。
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool
}
