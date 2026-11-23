//
//  Router.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/23.
//

@MainActor
final class Router {
    static let s = Router()
    
    var tools: [Persona: [Tool]] = [:]
    
    // 回傳有沒有 tool 吃掉。
    func send(_ e: Input.Kind, isRepeat: Bool = false) -> Bool {
        for t in tools[Editor.s.persona] ?? [] where t.handle(e, isRepeat: isRepeat) { return true }
        return false
    }

    func register(_ t: Tool, for personas: [Persona]) {
        for p in personas where !(tools[p] ?? []).contains(where: { $0 === t }) {
            tools[p, default: []].append(t)
        }
    }
}
