//
//  Reciever.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

@MainActor
protocol Reciever<T> {
    associatedtype T
    
    func on(_ signal: T)
}
