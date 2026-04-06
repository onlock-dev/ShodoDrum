//
//  DrumGrooveboxModels.swift
//  ShodoDrum
//
//  Ink stroke geometry and drum track models for ShodoDrum.
//

import CoreGraphics
import Foundation

// MARK: - Instruments

enum DrumInstrumentKind: Int, CaseIterable, Identifiable, Codable, Hashable {
    case kick = 0
    case hat
    case snare
    case tom
    case ride

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .kick: return "Kick"
        case .hat: return "Hat"
        case .snare: return "Snare"
        case .tom: return "Tom"
        case .ride: return "Ride"
        }
    }

    /// Top-to-bottom order in the main sequencer.
    static var sequencerOrder: [DrumInstrumentKind] {
        [.kick, .hat, .snare, .tom, .ride]
    }
}

// MARK: - Stroke geometry

/// One sample along a brush stroke; positions are normalized 0...1 in the painting canvas.
/// `lineWidth` is expressed as a fraction of the canvas minimum side (same units as a 0...1 canvas).
struct InkPoint: Equatable {
    var x: CGFloat
    var y: CGFloat
    /// Full line width at this sample (same normalized units as `DrawingMetrics`).
    var lineWidth: CGFloat
}

struct Stroke: Identifiable, Equatable {
    let id: UUID
    var points: [InkPoint]
    /// Baseline opacity / ink strength for this stroke (0...1); scales hit velocity.
    var baseOpacity: CGFloat

    init(id: UUID = UUID(), points: [InkPoint] = [], baseOpacity: CGFloat) {
        self.id = id
        self.points = points
        self.baseOpacity = baseOpacity
    }

    var peakLineWidth: CGFloat {
        points.map(\.lineWidth).max() ?? 0
    }

    /// Interpolated line width along the stroke centerline at normalized x, if the vertical scan hits the stroke.
    func lineWidth(atNormalizedX x: CGFloat) -> CGFloat? {
        guard points.count >= 2 else {
            if let p = points.first {
                let half = max(p.lineWidth * 0.5, 0.003)
                if abs(x - p.x) <= half { return p.lineWidth }
            }
            return nil
        }
        var best: CGFloat?
        for i in 0..<(points.count - 1) {
            let a = points[i]
            let b = points[i + 1]
            guard let t = Self.projectionT(x: x, from: a, to: b) else { continue }
            let w = a.lineWidth + CGFloat(t) * (b.lineWidth - a.lineWidth)
            if best == nil || w > best! { best = w }
        }
        return best
    }

    func hitVelocity(atNormalizedX x: CGFloat) -> CGFloat? {
        guard let w = lineWidth(atNormalizedX: x) else { return nil }
        return DrawingMetrics.normalizeWidth(w) * baseOpacity
    }

    private static func projectionT(x: CGFloat, from a: InkPoint, to b: InkPoint) -> Double? {
        let x0 = a.x, x1 = b.x
        let lo = min(x0, x1) - 0.002
        let hi = max(x0, x1) + 0.002
        guard x >= lo, x <= hi else { return nil }
        if abs(x1 - x0) < 1e-7 { return 0.5 }
        let t = Double((x - x0) / (x1 - x0))
        guard t >= -1e-5, t <= 1.00001 else { return nil }
        return min(1, max(0, t))
    }
}

// MARK: - Track

struct InstrumentTrack: Identifiable, Equatable {
    var kind: DrumInstrumentKind
    var strokes: [Stroke]

    var id: DrumInstrumentKind { kind }

    func maxHitVelocity(atNormalizedX x: CGFloat) -> CGFloat {
        strokes.compactMap { $0.hitVelocity(atNormalizedX: x) }.max() ?? 0
    }
}

// MARK: - Brush metrics (speed → width)

enum DrawingMetrics {
    /// Normalized width lower bound (fraction of min canvas side).
    static let normalizedMinWidth: CGFloat = 0.006
    /// Upper bound when brush slider is at max.
    static let normalizedMaxBrushCap: CGFloat = 0.14

    /// Maps touch speed (points / second in view space, assuming ~400pt reference height) to stroke width.
    /// Faster movement yields a thicker mark.
    static func widthFromSpeed(
        pointsPerSecond: CGFloat,
        brushCap: CGFloat
    ) -> CGFloat {
        let cap = min(max(brushCap, normalizedMinWidth), normalizedMaxBrushCap)
        let s = max(0, pointsPerSecond)
        let responsiveness: CGFloat = 380
        let t = 1 - exp(-s / responsiveness)
        let range = cap - normalizedMinWidth
        return normalizedMinWidth + range * min(1, t * 0.92 + 0.08)
    }

    static func normalizeWidth(_ w: CGFloat) -> CGFloat {
        let denom = normalizedMaxBrushCap - normalizedMinWidth
        guard denom > 1e-8 else { return 0 }
        let n = (w - normalizedMinWidth) / denom
        return min(1, max(0, n))
    }
}
