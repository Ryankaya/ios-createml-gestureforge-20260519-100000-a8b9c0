import Foundation
import Combine

enum RecordingState: Equatable {
    case idle
    case countdown(Int)
    case recording
    case captured(MotionWindow)
    case failed(String)
}

@MainActor
final class RecordingViewModel: ObservableObject {

    @Published var state: RecordingState = .idle
    @Published var selectedGestureID: UUID?

    private let motionService = MotionService.shared
    private var countdownTask: Task<Void, Never>?

    var isRecording: Bool {
        if case .recording = state { return true }
        return false
    }

    func startRecording(gestureID: UUID) {
        selectedGestureID = gestureID
        state = .countdown(3)
        countdownTask?.cancel()
        countdownTask = Task {
            for i in stride(from: 3, through: 1, by: -1) {
                state = .countdown(i)
                try? await Task.sleep(nanoseconds: 800_000_000)
                if Task.isCancelled { return }
            }
            state = .recording
            do {
                let window = try await motionService.recordWindow()
                state = .captured(window)
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }

    func cancel() {
        countdownTask?.cancel()
        countdownTask = nil
        state = .idle
    }

    func reset() {
        state = .idle
    }

    func confirmCapture(window: MotionWindow, library: GestureLibraryViewModel) {
        guard let id = selectedGestureID else { return }
        library.addWindow(window, to: id)
        state = .idle
    }
}
