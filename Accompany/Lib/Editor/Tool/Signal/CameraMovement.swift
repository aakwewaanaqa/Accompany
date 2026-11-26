//
//  CameraMove.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/25.
//

struct CameraMovement {
    var cam : Camera
}

@MainActor
extension CameraMovement : Signal {
    @MainActor protocol Receiver { func on(_ s: CameraMovement) }
    func deliver(to t: any Tool) { (t as? Receiver)?.on(self) }
}
