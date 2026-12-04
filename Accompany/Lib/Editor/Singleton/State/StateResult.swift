//
//  StateResult.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

enum StateResult {
    case pop(_ eatInput: Bool)
    case stay
    case chain(StateChain)
}
