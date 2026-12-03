//
//  StateBuilder.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/3.
//


import SwiftUI

@resultBuilder
enum StateBuilder {
    static func buildExpression(_ c : StateChain)              -> [StateChain] { [c] }
    static func buildBlock(_ cs : [StateChain]...)             -> [StateChain] { cs.flatMap { $0 } }
    static func buildOptional(_ c : [StateChain]?)             -> [StateChain] { c ?? [] }
    static func buildEither(first c : [StateChain])            -> [StateChain] { c }
    static func buildEither(second c : [StateChain])           -> [StateChain] { c }
}