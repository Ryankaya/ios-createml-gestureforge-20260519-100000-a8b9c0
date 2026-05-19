import SwiftUI

struct PlayView: View {

    @EnvironmentObject private var library: GestureLibraryViewModel
    @EnvironmentObject private var player: PlayViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // Big classification display
                    ClassificationDisplay(
                        result: player.currentResult,
                        gestures: library.gestures,
                        isPlaying: player.isPlaying
                    )

                    // Start / Stop
                    SessionToggle(
                        isPlaying: player.isPlaying,
                        isTrained: player.isTrained
                    ) {
                        if player.isPlaying {
                            player.stopSession()
                        } else {
                            player.startSession(gestures: library.gestures)
                        }
                    }

                    if let err = player.errorMessage {
                        Text(err)
                            .font(.caption).foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // Gesture note map
                    NoteMapView(gestures: library.gestures)

                    // History
                    if !player.history.isEmpty {
                        HistoryView(history: player.history, gestures: library.gestures) {
                            player.clearHistory()
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Perform")
            .onDisappear { player.stopSession() }
        }
    }
}

private struct ClassificationDisplay: View {
    let result: ClassificationResult?
    let gestures: [GestureClass]
    let isPlaying: Bool

    @State private var pulse = false

    private var matchedGesture: GestureClass? {
        guard let r = result else { return nil }
        return gestures.first(where: { $0.name == r.label })
    }

    var body: some View {
        ZStack {
            // Background pulse ring
            Circle()
                .stroke(matchedGesture?.color.opacity(0.3) ?? Color.gray.opacity(0.15),
                        lineWidth: pulse ? 12 : 0)
                .frame(width: 180, height: 180)
                .scaleEffect(pulse ? 1.3 : 1.0)
                .animation(.easeOut(duration: 0.5).repeatForever(autoreverses: true), value: pulse)

            Circle()
                .fill(
                    (matchedGesture?.color ?? Color(.systemGray5)).opacity(0.15)
                )
                .frame(width: 160, height: 160)

            VStack(spacing: 6) {
                if let r = result {
                    Text(r.label)
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(matchedGesture?.color ?? .primary)
                        .contentTransition(.opacity)
                    Text(r.confidencePercent)
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(.secondary)
                    if let g = matchedGesture {
                        Text(GestureClass.noteNames[g.note] ?? "–")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.tertiary)
                    }
                } else {
                    Image(systemName: isPlaying ? "waveform" : "play.circle")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text(isPlaying ? "Move your device…" : "Press Start")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .frame(height: 220)
        .onChange(of: result?.label) { _, _ in
            pulse = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { pulse = true }
        }
        .onAppear { pulse = isPlaying }
        .onChange(of: isPlaying) { _, new in pulse = new }
    }
}

private struct SessionToggle: View {
    let isPlaying: Bool
    let isTrained: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(
                isPlaying ? "Stop Session" : "Start Session",
                systemImage: isPlaying ? "stop.fill" : "play.fill"
            )
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                !isTrained ? Color(.systemGray4) :
                isPlaying ? Color.red.opacity(0.85) : Color.accentColor
            )
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(!isTrained)
    }
}

private struct NoteMapView: View {
    let gestures: [GestureClass]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Gesture → Note Map", systemImage: "pianokeys")
                .font(.headline)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: 8
            ) {
                ForEach(gestures) { g in
                    HStack(spacing: 8) {
                        Circle().fill(g.color).frame(width: 10, height: 10)
                        Text(g.name)
                            .font(.subheadline)
                        Spacer()
                        Text(GestureClass.noteNames[g.note] ?? "—")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(g.color.opacity(0.1))
                    )
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct HistoryView: View {
    let history: [ClassificationResult]
    let gestures: [GestureClass]
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Recent Classifications", systemImage: "clock.arrow.circlepath")
                    .font(.headline)
                Spacer()
                Button("Clear", action: onClear)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(history.prefix(10)) { item in
                let g = gestures.first(where: { $0.name == item.label })
                HStack {
                    Circle()
                        .fill(g?.color ?? .secondary)
                        .frame(width: 8, height: 8)
                    Text(item.label)
                        .font(.subheadline)
                    Spacer()
                    Text(item.confidencePercent)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Text(item.triggeredAt, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 2)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}

extension ClassificationResult: Identifiable {
    var id: Date { triggeredAt }
}
