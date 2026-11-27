//
//  ObjectSelected.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

import Foundation

struct NodeSelection {
    var selection: Set<UUID>
}

@MainActor
extension NodeSelection : Signal {
    @MainActor protocol Receiver { func on(_ s: NodeSelection) }
    func deliver(to t: any Tool) { (t as? Receiver)?.on(self) }
}
