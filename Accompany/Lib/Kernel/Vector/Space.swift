//
//  Space.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/19.
//

// 只當標籤用的空型別
enum Space {
    enum NED        {} // 航空：N 前方、E 右翼、D 往下
    enum Model      {}
    enum World      {} // RealityKit 慣例
    enum View       {} // 以 Camera 為原點，x 右 y 上 z 後
    enum Clip       {} // 像素單位，原點為中心點，x 右 y 下 z 是深度用於近與遠剪裁
    enum Projection {} // 像素單位，原點為中心點，x 右 y 下
    enum Canvas     {} // 像素單位，原點為左上點，x 右 y 下
}
