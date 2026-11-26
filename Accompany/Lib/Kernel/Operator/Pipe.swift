//
//  Pipe.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/11/24.
//

precedencegroup PipePrecedence {
    associativity: left              // a |> f |> g = (a |> f) |> g
    higherThan: AssignmentPrecedence  // 讓 let x = a |> f 成立
}
infix operator |>: PipePrecedence

func |> <A, B>(a: A, f: (A) -> B) -> B { f(a) }

infix operator |>?: PipePrecedence

func |>? <A, B>(a: A?, f: (A) -> B?) -> B? { a.flatMap(f) }

infix operator |>!?: PipePrecedence

func |>!? <A, B>(a: A?, f: (A) -> B?) -> B? { guard let real = a else { return nil }; return f(real) }
