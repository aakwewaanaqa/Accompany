//
//  ObjectSelected.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

struct NodeSelection {
    var selection: [Node]
}

@MainActor
extension NodeSelection : Signal {
    @MainActor protocol Receiver { func on(_ s: NodeSelection) }
    func deliver(to t: any Tool) { (t as? Receiver)?.on(self) }
}
