//
//  StageUpdate.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/27.
//

struct StageUpdate {
    
}

@MainActor
extension StageUpdate : Signal {
    @MainActor protocol Receiver { func on(_ s: StageUpdate) }
    func deliver(to t: any Tool) { (t as? Receiver)?.on(self) }
}
