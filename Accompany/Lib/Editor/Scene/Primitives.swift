//
//  Primitives.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/29.
//

enum Primitives {
    @MainActor
    static var stagePrimitives : [any StageObject] {
        var result : [any StageObject] = []
        result += grids
        result += axes
        return result
    }
    
    @MainActor
    static var axes : [any StageObject] {
        let anchorO  = AnchorObject(true, [0, 0, 0])

        var xNode    = StageNode(editorHidden: true, name: "_x_")
        let xAnchorB = AnchorObject(true, [100, 0, 0])
        let xShape   = ShapeLine(
            editorHidden: true,
            node: xNode.idh,
            anchorA: anchorO.idh,
            anchorB: xAnchorB.idh,
            style: CArtStyle(HueCrown.red)
        )
        xNode.shape = IdH(id: xShape.id)
        
        var yNode    = StageNode(editorHidden: true, name: "_y_")
        let yAnchorB = AnchorObject(true, [0, 100, 0])
        let yShape   = ShapeLine(
            editorHidden: true,
            node: yNode.idh,
            anchorA: anchorO.idh,
            anchorB: yAnchorB.idh,
            style: CArtStyle(HueCrown.green)
        )
        yNode.shape = IdH(id: yShape.id)
        
        var zNode    = StageNode(editorHidden: true, name: "_z_")
        let zAnchorB = AnchorObject(true, [0, 0, 100])
        let zShape   = ShapeLine(
            editorHidden: true,
            node: zNode.idh,
            anchorA: anchorO.idh,
            anchorB: zAnchorB.idh,
            style: CArtStyle(HueCrown.blue)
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
    
    @MainActor
    static var grids : [any StageObject] {
        func line (_ a : Vec3, _ b : Vec3, _ alpha : Double) -> [any StageObject] {
            var node    = StageNode(editorHidden: true, name: "")
            let anchorA = AnchorObject(true, a)
            let anchorB = AnchorObject(true, b)
            let shape   = ShapeLine(
                editorHidden: true,
                node: node.idh,
                anchorA: anchorA.idh,
                anchorB: anchorB.idh,
                style: CArtStyle(CColor(raw: [0, 0, 0, alpha]))
            )
            node.shape = IdH(id: shape.id)
            return [
                node,
                anchorA,
                anchorB,
                shape
            ]
        }
        
        let max = 100
        let min = -100
        let step = 2
        let f   = min / step
        let t   = max / step
        
        var result : [any StageObject] = []
        for i in f...t {
            let i     = Double(i)
            let v     = i * Double(step)
            let alpha = v.truncatingRemainder(dividingBy: 10) == 0 ? 0.2 : 0.1
            let objs  = line([v, 0, Double(min)], [v, 0, Double(max)], alpha)
            result += objs
        }
        for i in f...t {
            let i    = Double(i)
            let v    = i * Double(step)
            let alpha = v.truncatingRemainder(dividingBy: 10) == 0 ? 0.2 : 0.1
            let objs = line([Double(min), 0, v], [Double(max), 0, v], alpha)
            result += objs
        }
        return result
    }
}
