import Foundation
import Combine
import SwiftUI

@MainActor
final class PlayViewModel: ObservableObject {

    @Published var isPlaying = false
    @Published var currentResult: ClassificationResult?
    @Published var history: [ClassificationResult] = []
    @Published var errorMessage: String?

    private let motionService = MotionService.shared
    private let mlService = GestureMLService.shared
    private let audio = AudioSynthService.shared

    var isTrained: Bool { mlService.isTrained }

    func startSession(gestures: [GestureClass]) {
        guard mlService.isTrained else {
            errorMessage = "Please train the model first."
            return
        }
        isPlaying = true
        errorMessage = nil

        motionService.startContinuousClassification { [weak self] window in
            Task { @MainActor [weak self] in
                guard let self, self.isPlaying else { return }
                do {
                    let result = try self.mlService.predict(window: window)
                    self.currentResult = result
                    self.history.insert(result, at: 0)
                    if self.history.count > 30 { self.history.removeLast() }

                    // Play tone for the recognised gesture
                    if let gesture = gestures.first(where: { $0.name == result.label }),
                       result.confidence > 0.6 {
                        self.audio.play(frequency: gesture.frequencyHz)
                    }
                } catch {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func stopSession() {
        motionService.stopContinuousClassification()
        isPlaying = false
        currentResult = nil
    }

    func clearHistory() {
        history.removeAll()
    }
}
