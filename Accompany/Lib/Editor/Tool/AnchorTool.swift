//
//  AnchorTool.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

import SwiftUI

@MainActor
final class AnchorTool : Tool {
    static let selectSensitivity : Double              = 20
    
    var layerSelectedShapes      : [AnchorRenderable]  {
        Router.s.layer3.selectionSet.compactMap({
            $0.get()?.shape?.get() as? AnchorRenderable
        })
    }
    var renderedAnchors          : [RenderedAnchor]    = []
    var selectionSet             : Set<RenderedAnchor> = []
    var selected                 : RenderedAnchor?     {
        get { selectionSet.first }
        set {
            guard let newValue = newValue
            else {
                selectionSet = []
                return
            }
            selectionSet = [newValue]
        }
    }
    var hasSelection             : Bool                { !selectionSet.isEmpty }
    var isSingleSelection        : Bool                { selectionSet.count == 1 }
    var isMultiSelection         : Bool                { selectionSet.count > 1  }
    
    func hasSelected   (_ id: UUID) -> Bool {
        return selectionSet.map({ $0.id }).contains(where: { $0 == id })
    }
    func clearSelection() -> Void {
        selectionSet = []
        Repo.s.mutate({ _ in })
    }
    func renderAnchors (_ ctx: GraphicsContext, _ size: CGSize) -> Void {
        renderedAnchors = layerSelectedShapes.compactMap({
            $0.renderAnchors(ctx, size)
        }).flatMap({ $0 })
    }
    func tap           (_ p: CVec2<Space.Canvas>) -> Void {
        defer { Repo.s.mutate({ _ in }) }
        
        
        if isSingleSelection {
            selected =
                renderedAnchors
                .drop(while: { a in a.id == selected?.id })
                .first(where: { a in a.pos.dist(p) <= Self.selectSensitivity })
            return
        }
        
        if isMultiSelection {
            selected =
                renderedAnchors
                .drop(while: { a in selectionSet.contains(a)})
                .first(where: { a in a.pos.dist(p) <= Self.selectSensitivity })
            return
        }
        
        selected =
            renderedAnchors
            .first(where: { a in a.pos.dist(p) <= Self.selectSensitivity })
        return
    }
    
    var state : ToolState = ToolState()
    
    struct ToolState {
        func beginDragging() {
            
        }
        
        enum Mode {
            case drag(ToolState.Mode.DragMode)
            case rotate
            case scale
            
            enum DragMode {
                case cameraPlane
                case world(DragMode.Axis)
                
                enum Axis {
                    case x
                    case y
                    case z
                }
            }
        }
        
    }
}
