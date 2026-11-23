//
//  SceneSelectionTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

final class SceneSelectionTool : Tool {
    var activated: Bool = false
    
    func handle(_ e: Input.Kind, isRepeat: Bool) -> Bool {
        return false
    }
}
