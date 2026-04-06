//
//  DrumGrooveboxState.swift
//  ShodoDrum
//
//  Observable transport + track data, playhead quantization, and painting undo stacks.
//

import Combine
import CoreGraphics
import Foundation
import SwiftUI

@MainActor
final class DrumGrooveboxState: ObservableObject {

    /// Horizontal resolution for “step” triggering (playhead column).
    static let triggerColumns = 256

    @Published private(set) var tracks: [InstrumentTrack]
    @Published var isTransportPlaying = true
    @Published var loopDuration: TimeInterval = 3.2

    /// Brush controls for the painting surface (width cap in normalized canvas units).
    @Published var brushSize: Double = 0.07
    @Published var brushOpacity: Double = 0.92

    private var lastBucket: Int = -1
    private var lastPhase: Double = -1

    private var undoStacks: [DrumInstrumentKind: [[Stroke]]] = [:]
    private var redoStacks: [DrumInstrumentKind: [[Stroke]]] = [:]

    init() {
        tracks = DrumInstrumentKind.sequencerOrder.map { InstrumentTrack(kind: $0, strokes: []) }
    }

    func track(for kind: DrumInstrumentKind) -> InstrumentTrack {
        tracks.first { $0.kind == kind } ?? InstrumentTrack(kind: kind, strokes: [])
    }

    func binding(for kind: DrumInstrumentKind) -> Binding<[Stroke]> {
        Binding(
            get: {
                self.tracks.first { $0.kind == kind }?.strokes ?? []
            },
            set: { newValue in
                guard let idx = self.tracks.firstIndex(where: { $0.kind == kind }) else { return }
                var next = self.tracks
                next[idx].strokes = newValue
                self.tracks = next
            }
        )
    }

    /// Call from a `TimelineView` tick with phase in [0, 1).
    func playheadTick(phase: Double, audio: DrumGrooveboxAudioEngine) {
        guard isTransportPlaying else { return }
        let wrappedBack = lastPhase >= 0 && phase + 0.001 < lastPhase
        if wrappedBack {
            lastBucket = -1
        }
        lastPhase = phase

        let columns = Self.triggerColumns
        let b = min(columns - 1, max(0, Int(phase * Double(columns))))
        guard b != lastBucket else { return }
        lastBucket = b

        let nx = (CGFloat(b) + 0.5) / CGFloat(columns)
        for track in tracks {
            let v = track.maxHitVelocity(atNormalizedX: nx)
            if v > 0.035 {
                audio.trigger(track.kind, velocity: Float(v))
            }
        }
    }

    func resetPlayheadTracking() {
        lastBucket = -1
        lastPhase = -1
    }

    // MARK: - Undo / redo (per instrument)

    func snapshotUndo(for kind: DrumInstrumentKind) {
        let current = track(for: kind).strokes
        undoStacks[kind, default: []].append(current)
        redoStacks[kind] = []
        while let stacks = undoStacks[kind], stacks.count > 64 {
            undoStacks[kind] = Array(stacks.suffix(64))
        }
    }

    func undo(for kind: DrumInstrumentKind) {
        guard var past = undoStacks[kind], !past.isEmpty else { return }
        let previous = past.removeLast()
        undoStacks[kind] = past
        let current = track(for: kind).strokes
        redoStacks[kind, default: []].append(current)
        setStrokes(previous, for: kind)
    }

    func redo(for kind: DrumInstrumentKind) {
        guard var future = redoStacks[kind], !future.isEmpty else { return }
        let next = future.removeLast()
        redoStacks[kind] = future
        let current = track(for: kind).strokes
        undoStacks[kind, default: []].append(current)
        setStrokes(next, for: kind)
    }

    func canUndo(for kind: DrumInstrumentKind) -> Bool {
        !(undoStacks[kind] ?? []).isEmpty
    }

    func canRedo(for kind: DrumInstrumentKind) -> Bool {
        !(redoStacks[kind] ?? []).isEmpty
    }

    private func setStrokes(_ strokes: [Stroke], for kind: DrumInstrumentKind) {
        guard let idx = tracks.firstIndex(where: { $0.kind == kind }) else { return }
        var next = tracks
        next[idx].strokes = strokes
        tracks = next
    }
}
