//
//  Editor.swift
//  Accompany
//

import SwiftUI

// Unity 的 Selection / Tools：Editor 自己的狀態，全 app 一份，誰要就直接讀 Editor.s。
// 場景內容（CScene）不放這裡，那是文件，之後可能一個檔案一份。
// @Observable：View 的 body 讀到哪個屬性，那個屬性變了就重畫，全域的也一樣追得到。
@MainActor @Observable
final class Editor {
    static let s = Editor()

    var persona = Persona.object
    var selection: Set<Node.ID> = [] {   // 兩個 persona 共用
        // 物件從 selection 拿掉，它的點也跟著從 PathPersona 的選取拿掉。
        didSet {
            points = points.filter { selection.contains($0.node) }
        }
    }
    var points: Set<PointRef> = []      // PathPersona 選到的點，可以跨物件
    var modal = false                   // 正在 G / R：Input 才會把 X Y Z、Esc、Enter、左右鍵交出來

    private init() {}
}
