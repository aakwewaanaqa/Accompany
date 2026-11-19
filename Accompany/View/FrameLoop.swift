//
//  FrameLoop.swift
//  Accompany
//

import SwiftUI

#if os(macOS)
import AppKit

// 每次螢幕刷新呼叫一次 onFrame(dt)，就是 Unity 的 Update。
// SwiftUI 沒有這種東西，只能跟 AppKit 的 CADisplayLink 要。
struct FrameLoop: NSViewRepresentable {
    var paused: Bool
    var onFrame: (Double) -> Void

    func makeNSView(context: Context) -> FrameLoopView { FrameLoopView() }

    func updateNSView(_ view: FrameLoopView, context: Context) {
        view.onFrame = onFrame
        view.paused = paused
    }
}

final class FrameLoopView: NSView {
    var onFrame: (Double) -> Void = { _ in }
    var paused = true {
        didSet {
            guard paused != oldValue else { return }
            link?.isPaused = paused
            last = nil      // 恢復後第一幀不算 dt，免得一下跳很遠
        }
    }

    private var link: CADisplayLink?
    private var last: CFTimeInterval?

    // 不擋滑鼠，事件照樣給上面的 Canvas。
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    // displayLink 要知道是哪個螢幕，所以等 view 進了 window 才建立。
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        link?.invalidate()
        link = nil
        guard window != nil else { return }
        let link = displayLink(target: self, selector: #selector(tick))
        link.isPaused = paused
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        defer { last = link.timestamp }
        guard let last else { return }
        onFrame(link.timestamp - last)
    }
}
#endif
