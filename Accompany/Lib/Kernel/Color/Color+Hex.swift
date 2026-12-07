//
//  Color+Hex.swift
//  Accompany
//

import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// 語意色（.primary、.accentColor…）要先指定環境才有 RGB
    func c(in env: EnvironmentValues) -> CColor {
        let r = resolve(in: env)
        return [Double(r.red), Double(r.green), Double(r.blue), Double(r.opacity)].toCColor()
    }
}
