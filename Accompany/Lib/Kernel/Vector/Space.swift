//
//  Space.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

// 只當標籤用的空型別
enum Space {
    enum NED        {}   // 航空：N 前方、E 右翼、D 往下
    enum Model      {}
    enum World      {}   // RealityKit 慣例
    enum View       {}
    enum Projection {}
    enum Canvas     {}
}
