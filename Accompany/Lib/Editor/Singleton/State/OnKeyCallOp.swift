//
//  OnKeyCallOp.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/5.
//

import SwiftUI

struct OnKeyCallOp {
    var key : KeyEquivalent
    var mod : EventModifiers = EventModifiers()
    var onTrigger : () -> Void
}
