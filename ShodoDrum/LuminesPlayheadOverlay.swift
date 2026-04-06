//
//  LuminesPlayheadOverlay.swift
//  ShodoDrum
//
//  Vertical playhead with a soft cyan/white trail (Lumines-inspired).
//

import SwiftUI

struct LuminesPlayheadOverlay: View {
    /// Normalized horizontal position in 0...1 (left → right).
    var phase: CGFloat

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let x = min(w, max(0, phase * w))
            let trail = min(56, max(18, w * 0.09))
            Canvas { context, size in
                for step in stride(from: Int(trail), through: 0, by: -2) {
                    let offset = CGFloat(step)
                    let xi = x - offset
                    guard xi >= -2, xi <= size.width + 2 else { continue }
                    let edge = 1 - CGFloat(offset / trail)
                    let glow = pow(edge, 1.35)
                    let opacity = Double(glow) * 0.62
                    let lineWidth = 1.2 + (1 - edge) * 2.8
                    var path = Path()
                    path.move(to: CGPoint(x: xi, y: 0))
                    path.addLine(to: CGPoint(x: xi, y: size.height))
                    let color = Color(
                        red: 0.72 + 0.28 * glow,
                        green: 0.96,
                        blue: 1.0
                    ).opacity(opacity * 0.55 + 0.04)
                    context.stroke(path, with: .color(color), lineWidth: lineWidth)
                }
                var core = Path()
                core.move(to: CGPoint(x: x, y: 0))
                core.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(core, with: .color(.white.opacity(0.92)), lineWidth: 2.2)
                context.stroke(core, with: .color(Color.cyan.opacity(0.35)), lineWidth: 4.5)
            }
            .allowsHitTesting(false)
        }
    }
}

#if DEBUG
#Preview {
    ZStack {
        Color.gray.opacity(0.2)
        LuminesPlayheadOverlay(phase: 0.45)
    }
}
#endif
