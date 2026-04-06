//
//  DrumGrooveboxSequencerView.swift
//  ShodoDrum
//
//  Five-track overview, shared Lumines playhead, and links into painting screens.
//

import SwiftUI

struct DrumGrooveboxSequencerView: View {
    @EnvironmentObject private var groove: DrumGrooveboxState
    @EnvironmentObject private var drums: DrumGrooveboxAudioEngine

    var body: some View {
        NavigationStack {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !groove.isTransportPlaying)) { timeline in
                let phase = (timeline.date.timeIntervalSinceReferenceDate / groove.loopDuration)
                    .truncatingRemainder(dividingBy: 1.0)
                ZStack {
                    WashiPaperBackground()
                    VStack(spacing: 0) {
                        loopControls
                        ForEach(DrumInstrumentKind.sequencerOrder, id: \.self) { kind in
                            NavigationLink(value: kind) {
                                SequencerTrackRow(kind: kind)
                            }
                            .buttonStyle(.plain)
                            if kind != .ride {
                                Divider().opacity(0.28)
                            }
                        }
                    }
                    .padding(.top, 4)
                    LuminesPlayheadOverlay(phase: CGFloat(phase))
                }
                .onChange(of: timeline.date) { _, newDate in
                    let ph = (newDate.timeIntervalSinceReferenceDate / groove.loopDuration)
                        .truncatingRemainder(dividingBy: 1.0)
                    groove.playheadTick(phase: ph, audio: drums)
                }
                .onChange(of: groove.isTransportPlaying) { _, playing in
                    if !playing {
                        groove.resetPlayheadTracking()
                    }
                }
                .onAppear {
                    drums.startIfNeeded()
                }
            }
            .navigationTitle("Shodo Groove")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        groove.isTransportPlaying.toggle()
                    } label: {
                        Image(systemName: groove.isTransportPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel(groove.isTransportPlaying ? "Pause" : "Play")
                }
            }
            .navigationDestination(for: DrumInstrumentKind.self) { kind in
                InstrumentPaintingDetailView(instrument: kind)
            }
        }
    }

    private var loopControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Loop length")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.1f s", groove.loopDuration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: $groove.loopDuration, in: 1.2...10.0, step: 0.1)
                .tint(.brown.opacity(0.85))
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

private struct SequencerTrackRow: View {
    let kind: DrumInstrumentKind
    @EnvironmentObject private var groove: DrumGrooveboxState

    var body: some View {
        HStack(spacing: 12) {
            Text(kind.displayName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 56, alignment: .leading)
            MiniStrokeThumbnail(strokes: groove.track(for: kind).strokes)
                .frame(height: 54)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.black.opacity(0.045))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.06), lineWidth: 1)
                )
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .contentShape(Rectangle())
    }
}

private struct MiniStrokeThumbnail: View {
    let strokes: [Stroke]

    var body: some View {
        GeometryReader { geo in
            Canvas { rawContext, _ in
                var context = rawContext
                InkRenderer.draw(strokes: strokes, live: nil, in: &context, canvasSize: geo.size)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

#if DEBUG
#Preview {
    DrumGrooveboxSequencerView()
        .environmentObject(DrumGrooveboxState())
        .environmentObject(DrumGrooveboxAudioEngine())
}
#endif
