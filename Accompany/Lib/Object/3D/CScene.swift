//
//  CScene.swift
//  Accompany
//

import SwiftUI

// Unity 的 Scene：場景本身的內容。Editor 的選取、persona 這些不放這裡。
// camera 先放這裡，免得視角跟著 Editor 一起遺失；之後可能會有多台。
// class：SceneEditor 持有，tool 拿參照直接改，不用從 View 一路傳 Binding。
@MainActor @Observable
final class CScene {
    static let defaultBackground = Color(hex: 0x9ED06D)

    var nodes     : [Node]
    var camera     = Camera()
    var background = defaultBackground

    init(nodes: [Node]) { self.nodes = nodes }
}
