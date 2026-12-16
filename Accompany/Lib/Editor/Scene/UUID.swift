//
//  UUIDHandle.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import Foundation

@MainActor
struct UUIDHandle<T> : Hashable, Identifiable, Codable {
    var id : UUID
    
    func get () -> T? {
        Repo.s.getStage().objects.first(where: { $0.id == id }) as? T
    }
    
    @discardableResult
    func set (_ t: T) -> Bool {
        var edited = false
        Repo.s.mutate { f in
            guard
                let found = f.objects.firstIndex(where: { $0.id == id }),
                let newObject = t as? (any StageObject)
                    else { return }
            f.objects[found] = newObject
            edited = true
        }
        
        return edited
    }
    
    var readonly : RidH<T> {
        RidH(id: id)
    }
}

@MainActor
struct ReadOnlyUUIDHandle<T> : Hashable, Identifiable, Codable {
    var id : UUID
    
    func get () -> T? {
        Repo.s.getStage().objects.first(where: { $0.id == id }) as? T
    }
}

typealias IdH  = UUIDHandle
typealias RidH = ReadOnlyUUIDHandle

extension UUID {
    func idh<T>  (_ t: T.Type) -> IdH<T>  { UUIDHandle(id: self) }
    func ridh<T> (_ t: T.Type) -> RidH<T> { RidH(id: self) }
}
