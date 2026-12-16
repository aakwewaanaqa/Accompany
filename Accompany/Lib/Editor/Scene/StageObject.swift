//
//  StageObject.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import Foundation

@MainActor
protocol StageObject : Identifiable, Hashable, Codable {
    var id           : UUID { get }
    var editorHidden : Bool { get }
}

extension StageObject {
    @MainActor var idh  : IdH<Self>  { IdH(id: id)  }
    @MainActor var ridh : RidH<Self> { RidH(id: id) }
}
