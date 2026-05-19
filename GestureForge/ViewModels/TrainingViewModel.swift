import Foundation
import Combine

enum TrainingPhase: Equatable {
    case ready
    case extractingFeatures
    case fitting
    case done(TrainingResult)
    case failed(String)
}

@MainActor
final class TrainingViewModel: ObservableObject {

    @Published var phase: TrainingPhase = .ready
    @Published var progressValue: Double = 0.0

    private let mlService = GestureMLService.shared
    private var trainingTask: Task<Void, Never>?

    var canTrain: Bool {
        if case .extractingFeatures = phase { return false }
        if case .fitting = phase { return false }
        return true
    }

    func train(gestures: [GestureClass]) {
        trainingTask?.cancel()
        trainingTask = Task {
            phase = .extractingFeatures
            progressValue = 0.1

            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }

            phase = .fitting
            progressValue = 0.4

            do {
                let result = try await mlService.train(gestures: gestures)
                progressValue = 1.0
                phase = .done(result)
            } catch {
                phase = .failed(error.localizedDescription)
                progressValue = 0
            }
        }
    }

    func reset() {
        trainingTask?.cancel()
        phase = .ready
        progressValue = 0
        mlService.reset()
    }
}
