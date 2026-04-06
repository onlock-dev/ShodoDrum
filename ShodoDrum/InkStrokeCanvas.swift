//
//  InkStrokeCanvas.swift
//  ShodoDrum
//
//  Variable-width ink strokes from drag speed + shared drawing for previews.
//

import QuartzCore
import SwiftUI

struct InkStrokeCanvas: View {
    @Binding var strokes: [Stroke]
    var brushCap: CGFloat
    var baseOpacity: CGFloat
    var isInteractive: Bool
    /// Called once when a new stroke begins (e.g. push undo snapshot).
    var onPrepareUndo: (() -> Void)?

    @State private var liveStroke: Stroke?
    @State private var lastLocation: CGPoint?
    @State private var lastTime: CFTimeInterval?
    @State private var preparedUndoThisStroke = false

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            Canvas { rawContext, _ in
                var context = rawContext
                InkRenderer.draw(strokes: strokes, live: liveStroke, in: &context, canvasSize: size)
            }
            .contentShape(Rectangle())
            .modifier(GestureHook(
                isInteractive: isInteractive,
                size: size,
                brushCap: brushCap,
                baseOpacity: baseOpacity,
                strokes: $strokes,
                liveStroke: $liveStroke,
                lastLocation: $lastLocation,
                lastTime: $lastTime,
                preparedUndoThisStroke: $preparedUndoThisStroke,
                onPrepareUndo: onPrepareUndo
            ))
        }
    }
}

// MARK: - Gesture

private struct GestureHook: ViewModifier {
    var isInteractive: Bool
    var size: CGSize
    var brushCap: CGFloat
    var baseOpacity: CGFloat
    @Binding var strokes: [Stroke]
    @Binding var liveStroke: Stroke?
    @Binding var lastLocation: CGPoint?
    @Binding var lastTime: CFTimeInterval?
    @Binding var preparedUndoThisStroke: Bool
    var onPrepareUndo: (() -> Void)?

    @ViewBuilder
    func body(content: Content) -> some View {
        if isInteractive {
            content.gesture(dragGesture)
        } else {
            content
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if !preparedUndoThisStroke {
                    onPrepareUndo?()
                    preparedUndoThisStroke = true
                }
                let now = CACurrentMediaTime()
                let loc = value.location
                guard size.width > 1, size.height > 1 else { return }
                let nx = loc.x / size.width
                let ny = loc.y / size.height

                if let pl = lastLocation, let pt = lastTime {
                    let dt = now - pt
                    let dx = loc.x - pl.x
                    let dy = loc.y - pl.y
                    let dist = hypot(dx, dy)
                    let pps = CGFloat(dist / max(dt, 0.00012))
                    let w = DrawingMetrics.widthFromSpeed(pointsPerSecond: pps, brushCap: brushCap)
                    var s = liveStroke ?? Stroke(points: [], baseOpacity: baseOpacity)
                    s.baseOpacity = baseOpacity
                    s.points.append(InkPoint(x: nx, y: ny, lineWidth: w))
                    liveStroke = s
                } else {
                    let w = DrawingMetrics.widthFromSpeed(pointsPerSecond: 0, brushCap: brushCap)
                    liveStroke = Stroke(points: [InkPoint(x: nx, y: ny, lineWidth: w)], baseOpacity: baseOpacity)
                }
                lastLocation = loc
                lastTime = now
            }
            .onEnded { _ in
                preparedUndoThisStroke = false
                if let s = liveStroke, !s.points.isEmpty {
                    strokes.append(s)
                }
                liveStroke = nil
                lastLocation = nil
                lastTime = nil
            }
    }
}

// MARK: - Rendering

enum InkRenderer {
    static func draw(
        strokes: [Stroke],
        live: Stroke?,
        in context: inout GraphicsContext,
        canvasSize: CGSize
    ) {
        let ref = max(1, min(canvasSize.width, canvasSize.height))
        for stroke in strokes {
            drawStroke(stroke, in: &context, canvasSize: canvasSize, referenceMin: ref)
        }
        if let live {
            drawStroke(live, in: &context, canvasSize: canvasSize, referenceMin: ref)
        }
    }

    static func drawStroke(
        _ stroke: Stroke,
        in context: inout GraphicsContext,
        canvasSize: CGSize,
        referenceMin: CGFloat
    ) {
        guard stroke.points.count >= 2 else {
            if let p = stroke.points.first {
                let w = max(1, p.lineWidth * referenceMin)
                let c = CGPoint(x: p.x * canvasSize.width, y: p.y * canvasSize.height)
                var dot = Path()
                dot.addEllipse(in: CGRect(x: c.x - w * 0.5, y: c.y - w * 0.5, width: w, height: w))
                context.fill(dot, with: .color(Color.black.opacity(Double(stroke.baseOpacity))))
            }
            return
        }
        for i in 0..<(stroke.points.count - 1) {
            let a = stroke.points[i]
            let b = stroke.points[i + 1]
            let pa = CGPoint(x: a.x * canvasSize.width, y: a.y * canvasSize.height)
            let pb = CGPoint(x: b.x * canvasSize.width, y: b.y * canvasSize.height)
            let lw = max(1, (a.lineWidth + b.lineWidth) * 0.5 * referenceMin)
            var seg = Path()
            seg.move(to: pa)
            seg.addLine(to: pb)
            context.stroke(
                seg,
                with: .color(Color.black.opacity(Double(stroke.baseOpacity))),
                style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)
            )
        }
    }
}

#if DEBUG
#Preview {
    struct Holder: View {
        @State private var strokes: [Stroke] = []
        var body: some View {
            InkStrokeCanvas(
                strokes: $strokes,
                brushCap: 0.08,
                baseOpacity: 0.95,
                isInteractive: true,
                onPrepareUndo: nil
            )
            .frame(width: 320, height: 420)
            .border(Color.gray.opacity(0.3))
        }
    }
    return Holder()
}
#endif
