//
//  Signal.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/25.
//

@MainActor
protocol Signal {
    func deliver(to t: any Tool)
}
