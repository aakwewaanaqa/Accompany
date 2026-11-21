//
//  Path3Obj.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/21.
//

struct Path3Obj : SceneObject, Pathlike {
    var faces : [Face<Space.Model>] {[]}
    var paths : [Path3] { get { [path] } set { path = newValue[0] } }
    var path  : Path3 = Path3()
    var material : any Material = StyleMaterial()   // 外觀和曲線要切多細
}
