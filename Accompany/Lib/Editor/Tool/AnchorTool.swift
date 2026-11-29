//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

@MainActor
final class AnchorTool : Tool {
    var selectionSet : Set<IdH<ShapeAnchor>> = []
    var selected     : IdH<ShapeAnchor>? { selectionSet.first }
}
