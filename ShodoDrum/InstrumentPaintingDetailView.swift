//
//  InstrumentPaintingDetailView.swift
//  ShodoDrum
//
//  Full-size ink canvas with toolbars for one drum lane.
//

import SwiftUI

struct InstrumentPaintingDetailView: View {
    let instrument: DrumInstrumentKind
    @EnvironmentObject private var groove: DrumGrooveboxState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            topToolbar
            InkStrokeCanvas(
                strokes: groove.binding(for: instrument),
                brushCap: CGFloat(groove.brushSize),
                baseOpacity: CGFloat(groove.brushOpacity),
                isInteractive: true,
                onPrepareUndo: { groove.snapshotUndo(for: instrument) }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            bottomToolbar
        }
        .background(WashiPaperBackground())
        .navigationTitle(instrument.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }

    private var topToolbar: some View {
        HStack(spacing: 20) {
            Button {
                groove.undo(for: instrument)
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.body.weight(.medium))
            }
            .disabled(!groove.canUndo(for: instrument))
            .accessibilityLabel("Undo")

            Button {
                groove.redo(for: instrument)
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.body.weight(.medium))
            }
            .disabled(!groove.canRedo(for: instrument))
            .accessibilityLabel("Redo")

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var bottomToolbar: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Brush size")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Text(String(format: "%.0f%%", groove.brushSize / 0.12 * 100))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $groove.brushSize, in: 0.02...Double(DrawingMetrics.normalizedMaxBrushCap), step: 0.004)
                    .tint(.primary)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Opacity · velocity trim")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Text(String(format: "%.0f%%", groove.brushOpacity * 100))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: $groove.brushOpacity, in: 0.15...1.0, step: 0.01)
                    .tint(.primary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.bar)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        InstrumentPaintingDetailView(instrument: .kick)
            .environmentObject(DrumGrooveboxState())
    }
}
#endif
