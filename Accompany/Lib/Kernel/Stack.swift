//
//  Stack.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//

struct Stack<T> {
    var array : [T] = []
    var peak : T? { array.last }
    var isEmpty : Bool { array.isEmpty }
    
    mutating func push(_ t: T) {
        array.append(t)
    }
    
    @discardableResult
    mutating func pop() -> T? {
        guard array.count > 0 else { return nil }
        return array.removeLast()
    }
    
    init() {}

    init(array: [T]) {
        self.array = array
    }
}
