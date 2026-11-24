//
//  Plane.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/20.
//

struct Plane {
    var origin : Vec3
    var normal : Vec3
}

struct Ray {
    var origin    : Vec3
    var direction : Vec3
    
    // (origin + t·direction − p.origin)·n = 0 → t = (p.origin − origin)·n / (direction·n)
    // 平行（分母 0）或交點在背後（t < 0）就是沒打到。n 不用單位長，分子分母會抵消。
    func intersect(_ p: Plane) -> Vec3? {
        let denom = direction.dot(p.normal)
        guard abs(denom) > 1e-9 else { return nil }
        let t = (p.origin - origin).dot(p.normal) / denom
        return t >= 0 ? origin + direction * t : nil
    }
}
