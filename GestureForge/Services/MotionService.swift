import CoreMotion
import Combine
import Foundation

@MainActor
final class MotionService: ObservableObject {

    static let shared = MotionService()

    @Published private(set) var isRecording = false
    @Published private(set) var liveAccel: (x: Double, y: Double, z: Double) = (0, 0, 0)

    private let manager = CMMotionManager()
    private var buffer: [MotionSample] = []
    private let sampleHz: Double = 50
    private let windowDuration: Double = 1.5

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    private init() {
        manager.deviceMotionUpdateInterval = 1.0 / sampleHz
    }

    // Records exactly `windowDuration` seconds of motion and returns the window.
    func recordWindow() async throws -> MotionWindow {
        guard isAvailable else { throw GestureError.motionUnavailable }
        guard !isRecording else { throw GestureError.motionUnavailable }

        return try await withCheckedThrowingContinuation { continuation in
            self.buffer = []
            let queue = OperationQueue()
            queue.maxConcurrentOperationCount = 1

            self.isRecording = true

            self.manager.startDeviceMotionUpdates(to: queue) { [weak self] motion, error in
                guard let self, let motion else { return }
                let s = MotionSample(
                    ax: motion.userAcceleration.x,
                    ay: motion.userAcceleration.y,
                    az: motion.userAcceleration.z,
                    gx: motion.rotationRate.x,
                    gy: motion.rotationRate.y,
                    gz: motion.rotationRate.z,
                    timestamp: motion.timestamp
                )
                self.buffer.append(s)

                Task { @MainActor in
                    self.liveAccel = (s.ax, s.ay, s.az)
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + self.windowDuration) {
                self.manager.stopDeviceMotionUpdates()
                self.isRecording = false
                let captured = self.buffer
                self.buffer = []
                if captured.isEmpty {
                    continuation.resume(throwing: GestureError.motionUnavailable)
                } else {
                    continuation.resume(returning: MotionWindow(samples: captured))
                }
            }
        }
    }

    // Starts a continuous stream and calls `onWindow` every `windowDuration` seconds.
    func startContinuousClassification(onWindow: @escaping @Sendable (MotionWindow) -> Void) {
        guard isAvailable, !isRecording else { return }
        buffer = []
        isRecording = true
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        var lastFlush = Date()

        manager.startDeviceMotionUpdates(to: queue) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let s = MotionSample(
                ax: motion.userAcceleration.x,
                ay: motion.userAcceleration.y,
                az: motion.userAcceleration.z,
                gx: motion.rotationRate.x,
                gy: motion.rotationRate.y,
                gz: motion.rotationRate.z,
                timestamp: motion.timestamp
            )
            self.buffer.append(s)

            Task { @MainActor in
                self.liveAccel = (s.ax, s.ay, s.az)
            }

            let now = Date()
            if now.timeIntervalSince(lastFlush) >= self.windowDuration {
                let snapshot = self.buffer
                self.buffer = []
                lastFlush = now
                if !snapshot.isEmpty {
                    let window = MotionWindow(samples: snapshot)
                    onWindow(window)
                }
            }
        }
    }

    func stopContinuousClassification() {
        manager.stopDeviceMotionUpdates()
        buffer = []
        isRecording = false
    }
}
