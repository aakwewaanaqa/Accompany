//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

@MainActor
final class Router {
    static let s = Router()

    // 每個 tool 一份，Router 持有。要畫 Overlay 的 View 直接拿 Router.s.cursor。
    let cursor = KeyboardCursorTool()
    let path3  = Path3Tool()
    // 先問到的先吃：順序就是優先權。
    private(set) lazy var tools: [Tool] = [cursor, path3]

    // tool 要投影（camera）、要找 node 時用。SceneEditor 持有，這裡只借看。
    weak var scene: CScene?

    private init() {}
    
    // 回傳有沒有 tool 吃掉。
    func send(_ e: Input.Kind, isRepeat: Bool = false) -> Bool {
        for t in tools where t.handle(e, isRepeat: isRepeat) { return true }
        return false
    }
    
    func broadcast<T>(_ signal: T) {
        for t in tools {
            if let r = t as? any Reciever<T> {
                r.on(signal)
            }
        }
    }
}
