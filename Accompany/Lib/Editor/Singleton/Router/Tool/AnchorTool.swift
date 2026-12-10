//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    var layerSelectedShapes : [AnchorRenderable]  {
        Router.s.layerTool.selectionSet.compactMap({
            $0.get()?.shape?.get() as? AnchorRenderable
        })
    }
    
    var renderedHandle : [RenderedHandle] = []
    var selectionIds : Set<UUID> = []
    var selectionSet : Set<RenderedHandle> {
        Set(renderedHandle.filter({ selectionIds.contains($0.id) }))
    }
    var selected : RenderedHandle? {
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
        renderedHandle = layerSelectedShapes.compactMap({
            $0.renderAnchors(rc)
        }).flatMap({ $0 })
    }
    
    func tap (_ p : CVec2<Space.Canvas>, _ e : EventModifiers = EventModifiers()) -> Void {
        defer { Repo.s.mutate({ _ in }) }
        
        if (e.contains(.shift)) {
            if let newSelected =
                renderedHandle
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                .map({ $0.id }) { selectionIds.insert(newSelected) }
        } else {
            if isSingleSelection {
                selected =
                renderedHandle
                .first(where: { a in
                    a.id != selected?.id && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                return
            }
            
            if isMultiSelection {
                selected =
                renderedHandle
                .first(where: { a in
                    !selectionIds.contains(a.id) && a.pos.dist(p) <= Router.s.initArgs.selectSensitivity
                })
                return
            }
            
            selected =
            renderedHandle
            .first(where: { a in a.pos.dist(p) <= Router.s.initArgs.selectSensitivity })
        }
    }
}
