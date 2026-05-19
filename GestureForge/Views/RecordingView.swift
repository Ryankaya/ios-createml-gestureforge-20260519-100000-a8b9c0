import SwiftUI

struct RecordingView: View {

    @EnvironmentObject private var library: GestureLibraryViewModel
    @EnvironmentObject private var recorder: RecordingViewModel
    @EnvironmentObject private var motion: MotionService

    @State private var selectedID: UUID?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                GesturePicker(selectedID: $selectedID, gestures: library.gestures)

                Divider()

                if library.gestures.isEmpty {
                    ContentUnavailableView(
                        "No Gestures",
                        systemImage: "hand.raised",
                        description: Text("Add gesture classes in the Gestures tab first.")
                    )
                    .frame(maxHeight: .infinity)
                } else {
                    RecordingControlPanel(selectedID: $selectedID)
                        .frame(maxHeight: .infinity)
                }
            }
            .navigationTitle("Record")
            .onAppear {
                if selectedID == nil { selectedID = library.gestures.first?.id }
            }
        }
        .environmentObject(MotionService.shared)
    }
}

private struct GesturePicker: View {
    @Binding var selectedID: UUID?
    let gestures: [GestureClass]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(gestures) { g in
                    Button {
                        selectedID = g.id
                    } label: {
                        HStack(spacing: 6) {
                            Circle().fill(g.color).frame(width: 10, height: 10)
                            Text(g.name)
                                .fontWeight(selectedID == g.id ? .semibold : .regular)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(selectedID == g.id ? g.color.opacity(0.2) : Color(.systemGray6))
                                .strokeBorder(selectedID == g.id ? g.color : .clear, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
    }
}

private struct RecordingControlPanel: View {

    @Binding var selectedID: UUID?
    @EnvironmentObject private var library: GestureLibraryViewModel
    @EnvironmentObject private var recorder: RecordingViewModel

    private var selectedGesture: GestureClass? {
        library.gestures.first(where: { $0.id == selectedID })
    }

    var body: some View {
        VStack(spacing: 24) {

            // Live waveform mini display
            LiveWaveformView()
                .frame(height: 80)
                .padding(.horizontal)

            // State display
            Group {
                switch recorder.state {
                case .idle:
                    VStack(spacing: 6) {
                        if let g = selectedGesture {
                            Text("Ready to record")
                                .font(.headline)
                            Text("\(g.sampleCount) sample\(g.sampleCount == 1 ? "" : "s") recorded")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }

                case .countdown(let n):
                    VStack(spacing: 6) {
                        Text("Get ready…")
                            .font(.headline)
                        Text("\(n)")
                            .font(.system(size: 72, weight: .bold, design: .rounded))
                            .foregroundStyle(selectedGesture?.color ?? .accentColor)
                            .contentTransition(.numericText())
                    }

                case .recording:
                    VStack(spacing: 8) {
                        Text("Recording!")
                            .font(.title2.bold())
                            .foregroundStyle(.red)
                        Text("Perform your gesture now")
                            .font(.subheadline).foregroundStyle(.secondary)
                        ProgressView()
                    }

                case .captured(let window):
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(.green)
                        Text("Captured \(window.samples.count) samples")
                            .font(.headline)
                        HStack(spacing: 16) {
                            Button("Discard") {
                                recorder.reset()
                            }
                            .buttonStyle(.bordered)
                            Button("Save") {
                                recorder.confirmCapture(window: window, library: library)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }

                case .failed(let msg):
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.orange)
                        Text(msg)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                        Button("Try Again") { recorder.reset() }
                            .buttonStyle(.bordered)
                    }
                }
            }
            .frame(height: 140)

            // Record button
            if case .idle = recorder.state {
                Button {
                    guard let id = selectedID else { return }
                    recorder.startRecording(gestureID: id)
                } label: {
                    Label("Record Gesture", systemImage: "record.circle")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedGesture?.color ?? .accentColor)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal)
                .disabled(selectedID == nil)
            }

            if case .countdown = recorder.state {
                Button("Cancel") { recorder.cancel() }
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Sample list for selected gesture
            if let g = selectedGesture, !g.windows.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Recorded Samples")
                        .font(.caption.uppercaseSmallCaps())
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)

                    List {
                        ForEach(g.windows) { win in
                            HStack {
                                Image(systemName: "waveform").foregroundStyle(g.color)
                                VStack(alignment: .leading) {
                                    Text("Sample")
                                        .font(.subheadline)
                                    Text(win.capturedAt, style: .relative)
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(win.samples.count) pts")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .onDelete { offsets in
                            library.deleteWindows(for: g.id, at: offsets)
                        }
                    }
                    .listStyle(.plain)
                    .frame(height: 180)
                }
            }
        }
        .padding(.top)
    }
}

private struct LiveWaveformView: View {

    @State private var values: [Double] = Array(repeating: 0, count: 40)
    @StateObject private var motion = MotionService.shared
    private let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            let barWidth = geo.size.width / CGFloat(values.count)
            HStack(spacing: 1) {
                ForEach(0..<values.count, id: \.self) { i in
                    let normalized = min(1, abs(values[i]) * 4)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.accentColor.opacity(0.3 + 0.7 * normalized))
                        .frame(
                            width: max(1, barWidth - 1),
                            height: max(2, normalized * geo.size.height)
                        )
                        .frame(maxHeight: .infinity, alignment: .center)
                }
            }
        }
        .onReceive(timer) { _ in
            let v = sqrt(
                motion.liveAccel.x * motion.liveAccel.x +
                motion.liveAccel.y * motion.liveAccel.y +
                motion.liveAccel.z * motion.liveAccel.z
            )
            values.removeFirst()
            values.append(v)
        }
    }
}
