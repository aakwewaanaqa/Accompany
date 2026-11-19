import SwiftUI

// 畫布：原點在畫面正中央，葉子用這個座標系存，視窗怎麼縮放葉子都在中間。
struct LeafCanvas: View {
    @Binding var leaf: Leaf
    var style: LeafStyle

    @State private var hovered: Leaf.Handle?
    @State private var dragging: Leaf.Handle?
    // 按下時手指和控制點中心的差，拖曳時補回去，控制點才不會一按就跳到手指底下。
    @State private var grabOffset = CGPoint.zero
    @State private var dragBegan = false

    private let handleRadius: CGFloat = 7
    #if os(macOS)
    private let hitRadius: CGFloat = 14
    #else
    private let hitRadius: CGFloat = 28 // 手指比游標粗，觸控範圍放大
    #endif

    var body: some View {
        GeometryReader { geo in
            let origin = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            Canvas { ctx, size in
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(style.background))
                drawDotGrid(ctx, size: size, origin: origin)

                ctx.translateBy(x: origin.x, y: origin.y)

                let path = leaf.path
                ctx.fill(path, with: .color(style.fill))
                ctx.stroke(path, with: .color(style.stroke), lineWidth: style.strokeWidth)

                drawGuides(ctx)
                for handle in Leaf.Handle.allCases {
                    drawHandle(ctx, handle)
                }
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(origin: origin))
            .onContinuousHover { phase in
                switch phase {
                case .active(let p): hovered = hitTest(p - origin)
                case .ended: hovered = nil
                }
            }
            #if os(macOS)
            .pointerStyle(hovered != nil || dragging != nil ? .grabIdle : .default)
            #endif
        }
    }

    // MARK: - 互動

    private func dragGesture(origin: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { g in
                if !dragBegan {
                    dragBegan = true
                    let start = g.startLocation - origin
                    dragging = hitTest(start)
                    if let handle = dragging {
                        grabOffset = leaf.position(of: handle) - start
                    }
                }
                guard let handle = dragging else { return }
                leaf.move(handle, to: g.location - origin + grabOffset)
            }
            .onEnded { _ in
                dragBegan = false
                dragging = nil
            }
    }

    // 先比尖端和寬度，最後才比根部：葉子很小時三點會疊在一起，根部最好用平移救回來。
    private func hitTest(_ p: CGPoint) -> Leaf.Handle? {
        [Leaf.Handle.tip, .width, .root]
            .map { ($0, leaf.position(of: $0).distance(to: p)) }
            .filter { $0.1 <= hitRadius }
            .min { $0.1 < $1.1 }?
            .0
    }

    // MARK: - 繪製

    private func drawDotGrid(_ ctx: GraphicsContext, size: CGSize, origin: CGPoint) {
        let spacing: CGFloat = 40
        let startX = origin.x.truncatingRemainder(dividingBy: spacing)
        let startY = origin.y.truncatingRemainder(dividingBy: spacing)
        var dots = Path()
        for x in stride(from: startX, through: size.width, by: spacing) {
            for y in stride(from: startY, through: size.height, by: spacing) {
                dots.addEllipse(in: CGRect(x: x - 1, y: y - 1, width: 2, height: 2))
            }
        }
        ctx.fill(dots, with: .color(.black.opacity(0.12)))
    }

    private func drawGuides(_ ctx: GraphicsContext) {
        var axis = Path()
        axis.move(to: leaf.root)
        axis.addLine(to: leaf.tip)
        var width = Path()
        width.move(to: leaf.stemEnd)
        width.addLine(to: leaf.widthHandle)

        let dashed = StrokeStyle(lineWidth: 1, dash: [4, 4])
        ctx.stroke(axis, with: .color(.white.opacity(0.7)), style: dashed)
        ctx.stroke(width, with: .color(.white.opacity(0.7)), style: dashed)
    }

    private func drawHandle(_ ctx: GraphicsContext, _ handle: Leaf.Handle) {
        let p = leaf.position(of: handle)
        let active = handle == dragging || (dragging == nil && handle == hovered)
        let r = active ? handleRadius * 1.4 : handleRadius
        let circle = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
        ctx.fill(circle, with: .color(active ? .accentColor : .white))
        ctx.stroke(circle, with: .color(.black.opacity(0.6)), lineWidth: 1.5)
    }
}

struct LeafStyle {
    var background = Color(hex: 0x9ED06D)
    var fill = Color(hex: 0xA8DF11)
    var stroke = Color(hex: 0x81C217)
    var strokeWidth: CGFloat = 2
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
