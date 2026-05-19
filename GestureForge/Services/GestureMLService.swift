import Foundation
import CoreML
import CreateMLComponents
import CoreMotion

// GestureMLService: On-device gesture classifier using CreateMLComponents LinearClassifier.
// Training pipeline: extract 18 statistical features from each 1.5-second motion window,
// then fit a LinearClassifier<String> (logistic regression) on the resulting feature vectors.
@MainActor
final class GestureMLService: ObservableObject {

    static let shared = GestureMLService()

    @Published private(set) var isTrained = false
    @Published private(set) var isTraining = false
    @Published private(set) var lastResult: TrainingResult?

    // Type-erased prediction closure avoids storing the opaque Fitted type as a property.
    private var predictFn: ((MLShapedArray<Float>) throws -> (label: String, confidence: Double))?

    private init() {}

    func train(gestures: [GestureClass]) async throws -> TrainingResult {
        let minSamples = 3
        for g in gestures {
            guard g.windows.count >= minSamples else {
                throw GestureError.notEnoughData(minimum: minSamples)
            }
        }

        isTraining = true
        defer { isTraining = false }

        let start = Date()

        // Build annotated dataset: (featureVector, label)
        var annotated: [AnnotatedFeature<MLShapedArray<Float>, String>] = []
        for gesture in gestures {
            for window in gesture.windows {
                let vec = window.featureVector  // [Float] length 18
                let shaped = MLShapedArray<Float>(scalars: vec, shape: [MotionWindow.featureCount])
                annotated.append(AnnotatedFeature(feature: shaped, annotation: gesture.name))
            }
        }

        // Shuffle for better generalisation
        annotated.shuffle()

        // 80/20 train-validation split
        let splitIdx = max(1, Int(Double(annotated.count) * 0.8))
        let trainSet = Array(annotated.prefix(splitIdx))
        let validSet = Array(annotated.suffix(from: splitIdx))

        // Convert to async sequences for CreateMLComponents API
        let trainStream = AsyncStream(AnnotatedFeature<MLShapedArray<Float>, String>.self) { cont in
            for item in trainSet { cont.yield(item) }
            cont.finish()
        }
        let validStream = AsyncStream(AnnotatedFeature<MLShapedArray<Float>, String>.self) { cont in
            for item in validSet { cont.yield(item) }
            cont.finish()
        }

        // Train using CreateMLComponents LinearClassifier (logistic regression)
        let classifier = LinearClassifier<String>()
        let (fitted, _) = try await classifier.fitted(
            to: trainStream,
            validateOn: validStream
        )

        // Capture fitted model in a closure to erase its concrete type
        self.predictFn = { features in
            let distribution = try fitted.applied(to: features)
            // ClassificationDistribution is a sequence of (feature: String, confidence: Double)
            guard let top = distribution.max(by: { $0.confidence < $1.confidence }) else {
                throw GestureError.notTrained
            }
            return (label: top.feature, confidence: top.confidence)
        }

        self.isTrained = true

        // Compute training accuracy on the full training set
        var correct = 0
        for item in trainSet {
            if let prediction = try? self.predict(window: nil, featureVec: item.feature),
               prediction.label == item.annotation {
                correct += 1
            }
        }
        let accuracy = trainSet.isEmpty ? 0 : Double(correct) / Double(trainSet.count)
        let sampleCount = annotated.count
        let duration = Date().timeIntervalSince(start)
        let result = TrainingResult(
            accuracy: accuracy,
            classCount: gestures.count,
            sampleCount: sampleCount,
            durationSeconds: duration,
            trainedAt: Date()
        )
        self.lastResult = result
        return result
    }

    func predict(window: MotionWindow?, featureVec: MLShapedArray<Float>? = nil) throws -> ClassificationResult {
        guard let fn = predictFn else { throw GestureError.notTrained }
        let features: MLShapedArray<Float>
        if let fv = featureVec {
            features = fv
        } else if let w = window {
            features = MLShapedArray<Float>(scalars: w.featureVector, shape: [MotionWindow.featureCount])
        } else {
            throw GestureError.notTrained
        }
        let (label, confidence) = try fn(features)
        return ClassificationResult(label: label, confidence: confidence, triggeredAt: Date())
    }

    func reset() {
        predictFn = nil
        isTrained = false
        lastResult = nil
    }
}
