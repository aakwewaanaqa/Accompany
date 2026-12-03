//
//  Primitives.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

enum Primitives {
    @MainActor
    static var axes : [any StageObject] {
        let anchorO  = ShapeAnchor(true, [0, 0, 0])

        var xNode    = StageNode(editorHidden: true, name: "_x_")
        let xAnchorB = ShapeAnchor(true, [100, 0, 0])
        let xShape   = ShapeLine(
            editorHidden: true,
            node: xNode.idh,
            anchorA: anchorO.idh,
            anchorB: xAnchorB.idh,
            style: CShapeStyle(HueCrown.red)
        )
        xNode.shape = IdH(id: xShape.id)
        
        var yNode    = StageNode(editorHidden: true, name: "_y_")
        let yAnchorB = ShapeAnchor(true, [0, 100, 0])
        let yShape   = ShapeLine(
            editorHidden: true,
            node: yNode.idh,
            anchorA: anchorO.idh,
            anchorB: yAnchorB.idh,
            style: CShapeStyle(HueCrown.green)
        )
        yNode.shape = IdH(id: yShape.id)
        
        var zNode    = StageNode(editorHidden: true, name: "_z_")
        let zAnchorB = ShapeAnchor(true, [0, 0, 100])
        let zShape   = ShapeLine(
            editorHidden: true,
            node: zNode.idh,
            anchorA: anchorO.idh,
            anchorB: zAnchorB.idh,
            style: CShapeStyle(HueCrown.blue)
        )
        zNode.shape = IdH(id: zShape.id)
        
        return [
            anchorO,
            
            xNode,
            xAnchorB,
            xShape,
            
            yNode,
            yAnchorB,
            yShape,
            
            zNode,
            zAnchorB,
            zShape
        ]
    }
}
