import SwiftUI

struct TrainingView: View {

    @EnvironmentObject private var library: GestureLibraryViewModel
    @EnvironmentObject private var trainer: TrainingViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // Readiness checklist
                    ReadinessCard(gestures: library.gestures)

                    // Training trigger
                    TrainButton(
                        canTrain: library.canTrain && trainer.canTrain,
                        phase: trainer.phase
                    ) {
                        trainer.train(gestures: library.gestures)
                    }

                    // Progress
                    if case .extractingFeatures = trainer.phase {
                        ProgressCard(title: "Extracting features…", value: trainer.progressValue)
                    }
                    if case .fitting = trainer.phase {
                        ProgressCard(title: "Fitting LinearClassifier…", value: trainer.progressValue)
                    }

                    // Result
                    if case .done(let result) = trainer.phase {
                        ResultCard(result: result)
                    }

                    if case .failed(let msg) = trainer.phase {
                        ErrorCard(message: msg) { trainer.reset() }
                    }

                    // Technical explainer
                    ExplainerCard()
                }
                .padding()
            }
            .navigationTitle("Train")
            .toolbar {
                if case .done = trainer.phase {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Reset") { trainer.reset() }
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
    }
}

private struct ReadinessCard: View {
    let gestures: [GestureClass]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Readiness", systemImage: "checklist")
                .font(.headline)

            ForEach(gestures) { g in
                HStack {
                    Circle().fill(g.color).frame(width: 8, height: 8)
                    Text(g.name)
                    Spacer()
                    let ok = g.sampleCount >= 3
                    Label("\(g.sampleCount) sample\(g.sampleCount == 1 ? "" : "s")",
                          systemImage: ok ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(ok ? .green : .orange)
                }
            }

            if gestures.count < 2 {
                Text("Need at least 2 gesture classes.")
                    .font(.caption).foregroundStyle(.orange)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct TrainButton: View {
    let canTrain: Bool
    let phase: TrainingPhase
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(
                phase == .ready ? "Train On-Device Model" : "Training…",
                systemImage: "brain.head.profile"
            )
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(canTrain ? Color.accentColor : Color(.systemGray4))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(!canTrain)
    }
}

private struct ProgressCard: View {
    let title: String
    let value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.subheadline)
                Spacer()
                ProgressView()
            }
            ProgressView(value: value)
                .tint(.accentColor)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct ResultCard: View {
    let result: TrainingResult

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 44))
                .foregroundStyle(.green)

            Text("Model Trained!")
                .font(.title2.bold())

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(label: "Accuracy", value: result.accuracyPercent, icon: "percent")
                StatTile(label: "Classes", value: "\(result.classCount)", icon: "square.grid.2x2")
                StatTile(label: "Samples", value: "\(result.sampleCount)", icon: "waveform")
                StatTile(label: "Duration", value: String(format: "%.1fs", result.durationSeconds), icon: "clock")
            }

            Text("CreateMLComponents · LinearClassifier · On-Device")
                .font(.caption2.monospaced())
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct StatTile: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(.accentColor)
            Text(value).font(.title3.bold())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(.tertiarySystemGroupedBackground)))
    }
}

private struct ErrorCard: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 36)).foregroundStyle(.orange)
            Text(message)
                .font(.subheadline).multilineTextAlignment(.center)
            Button("Try Again", action: onRetry)
                .buttonStyle(.bordered)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}

private struct ExplainerCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("How It Works", systemImage: "info.circle")
                .font(.headline)

            Text("GestureForge uses **CreateMLComponents.LinearClassifier** to train a logistic-regression model entirely on your device:")
                .font(.caption).foregroundStyle(.secondary)

            ForEach([
                "1. Collect 1.5-second motion windows via CoreMotion at 50 Hz",
                "2. Extract 18 statistical features (mean, std, maxAbs) per axis",
                "3. Fit LinearClassifier<String> on an AsyncStream of annotated MLShapedArray<Float> feature vectors",
                "4. Classify new gestures with the fitted model in real-time"
            ], id: \.self) { step in
                Text(step).font(.caption2).foregroundStyle(.tertiary)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
    }
}
