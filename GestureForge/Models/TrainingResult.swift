import Foundation

struct TrainingResult: Sendable {
    let accuracy: Double
    let classCount: Int
    let sampleCount: Int
    let durationSeconds: Double
    let trainedAt: Date

    var accuracyPercent: String {
        String(format: "%.1f%%", accuracy * 100)
    }
}

struct ClassificationResult: Equatable {
    let label: String
    let confidence: Double
    let triggeredAt: Date

    var confidencePercent: String {
        String(format: "%.0f%%", confidence * 100)
    }
}

enum GestureError: LocalizedError {
    case notEnoughData(minimum: Int)
    case notTrained
    case motionUnavailable
    case trainingFailed(String)

    var errorDescription: String? {
        switch self {
        case .notEnoughData(let min):
            return "Need at least \(min) recording(s) per gesture."
        case .notTrained:
            return "Train the model first."
        case .motionUnavailable:
            return "Motion sensors are unavailable on this device."
        case .trainingFailed(let reason):
            return "Training failed: \(reason)"
        }
    }
}
