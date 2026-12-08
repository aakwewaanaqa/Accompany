//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    static let selectSensitivity : Double = 30
    
    var layerSelectedShapes : [AnchorRenderable]  {
        Router.s.layerTool.selectionSet.compactMap({
            $0.get()?.shape?.get() as? AnchorRenderable
        })
    }
    
    var renderedAnchors : [RenderedAnchor] = []
    var selectionIds : Set<UUID> = []
    var selectionSet : Set<RenderedAnchor> {
        Set(renderedAnchors.filter({ selectionIds.contains($0.id) }))
    }
    var selected : RenderedAnchor? {
        get { selectionSet.first }
        set { selectionIds = newValue.map({ [$0.id] }) ?? [] }
    }
    var hasSelection : Bool { !selectionIds.isEmpty }
    var isSingleSelection : Bool { selectionIds.count == 1 }
    var isMultiSelection : Bool { selectionIds.count > 1  }

    func hasSelected (_ id: UUID) -> Bool {
        return selectionIds.contains(id)
    }
    
    func clearSelection() -> Void {
        selectionIds = []
        Repo.s.mutate({ _ in })
    }
    
    func renderAnchors (_ rc: RenderContext) -> Void {
        renderedAnchors = layerSelectedShapes.compactMap({
            $0.renderAnchors(rc)
        }).flatMap({ $0 })
    }
    
    func tap (_ p: CVec2<Space.Canvas>) -> Void {
        defer { Repo.s.mutate({ _ in }) }
        
        if isSingleSelection {
            selected =
                renderedAnchors
                .first(where: { a in
                    a.id != selected?.id && a.pos.dist(p) <= Self.selectSensitivity
                })
            return
        }
        
        if isMultiSelection {
            selected =
                renderedAnchors
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Self.selectSensitivity
                })
            return
        }
        
        selected =
            renderedAnchors
            .first(where: { a in a.pos.dist(p) <= Self.selectSensitivity })
        return
    }
}
