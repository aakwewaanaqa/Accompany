//
//  Click.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

struct Click {
    var point: CVec2<Space.Projection>
}

@MainActor
extension Click : Signal {
    @MainActor protocol Receiver { func on(_ signal : Click) }
    func deliver(to t: any Tool) { (t as? Receiver)?.on(self) }
}
