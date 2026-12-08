//
//  NSTicker.swift
//  Accompany
//
//  Created by 鄭小馬 on 2026/12/8.
//

import ObjectiveC
import QuartzCore
import AppKit

@MainActor
final class NSTickerTool : NSObject {
    private var link    : CADisplayLink?
    private var tickers : [(Double) -> Bool] = []
    
    func addTicker (_ t : @escaping (Double) -> Bool) {
        tickers += [t]
        mayStart()
    }
    
    private func mayStart() {
        guard link == nil else { return }
        link = NSScreen.main?.displayLink(target: self, selector: #selector(tick(_:)))
        link?.add(to: .main, forMode: .common)
    }

    private func mayStop() {
        guard tickers.isEmpty && link != nil else { return }
        link?.invalidate()
        link = nil
    }

    /// @objc 是必須要加的
    @objc private func tick(_ link: CADisplayLink) {
        let dt = link.targetTimestamp - link.timestamp
        tickers.removeAll { $0(dt) }   // 每個跑一次，回傳 true 的就移除
        mayStop()
    }
}
