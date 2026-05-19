import Foundation

struct MotionSample: Codable, Sendable {
    let ax: Double
    let ay: Double
    let az: Double
    let gx: Double
    let gy: Double
    let gz: Double
    let timestamp: Double

    static var zero: MotionSample {
        MotionSample(ax: 0, ay: 0, az: 0, gx: 0, gy: 0, gz: 0, timestamp: 0)
    }
}

struct MotionWindow: Codable, Sendable, Identifiable {
    let id: UUID
    let samples: [MotionSample]
    let capturedAt: Date

    init(samples: [MotionSample]) {
        self.id = UUID()
        self.samples = samples
        self.capturedAt = Date()
    }

    // Extract 18 statistical features: mean, std, maxAbs per axis (ax, ay, az, gx, gy, gz)
    var featureVector: [Float] {
        let axes: [(String, KeyPath<MotionSample, Double>)] = [
            ("ax", \.ax), ("ay", \.ay), ("az", \.az),
            ("gx", \.gx), ("gy", \.gy), ("gz", \.gz)
        ]
        var features: [Float] = []
        features.reserveCapacity(18)
        for (_, kp) in axes {
            let values = samples.map { $0[keyPath: kp] }
            let mean = values.reduce(0, +) / Double(values.count)
            let variance = values.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(values.count)
            let std = sqrt(variance)
            let maxAbs = values.map { abs($0) }.max() ?? 0
            features.append(Float(mean))
            features.append(Float(std))
            features.append(Float(maxAbs))
        }
        return features
    }

    static let featureCount = 18
}
