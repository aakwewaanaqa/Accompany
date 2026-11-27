//
//  CameraTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/27.
//

final class CameraTool : Tool {
    var activated : Bool = true
    
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        guard activated else { return false }
        
        switch e {
        case .key(.a, shift: false): Repo.s.mutate({ s in
            s.renderingCamera.fly([1, 0, 0].toCVec3(), 1)
        })
        default: return false
        }
        
        return true
    }
}
