//
//  VectorProduction.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

precedencegroup VectorProductionPrecedence {
    associativity: left
    higherThan: AdditionPrecedence
    lowerThan:  MultiplicationPrecedence
}

infix operator •: VectorProductionPrecedence

/// Unicode => Option + 00D7
infix operator ×: VectorProductionPrecedence
