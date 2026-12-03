//
//  StatePulseType.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

enum StatePulseType {
    case focusChanged(String)
    case pulse
    case inputKey(KeyEquivalent, EventModifiers)
}