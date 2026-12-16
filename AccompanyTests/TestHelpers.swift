//
//  TestHelpers.swift
//  AccompanyTests
//

@testable import Accompany

extension StageObject {
    /// 型別和每個欄位都要一樣：other 轉不成自己的型別就算不同
    func isSame(as other: any StageObject) -> Bool {
        (other as? Self) == self
    }
}

/// 兩串物件逐一比較（含順序）
@MainActor
func sameObjects(_ a: [any StageObject], _ b: [any StageObject]) -> Bool {
    a.count == b.count && zip(a, b).allSatisfy { $0.isSame(as: $1) }
}
