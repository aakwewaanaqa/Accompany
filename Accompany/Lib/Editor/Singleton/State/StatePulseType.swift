//
//  StatePulseType.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

enum StatePulseType {
    case pulse
    case inputKey(KeyEquivalent, EventModifiers)
    case cursorMove(CVec2<Space.Canvas>)
    case cursorScroll(CVec2<Space.Canvas>, EventModifiers)
}
