import AVFoundation
import Foundation

// Synthesises a sine-wave tone for a given frequency using AVAudioEngine.
@MainActor
final class AudioSynthService {

    static let shared = AudioSynthService()

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private var isEngineRunning = false

    private init() {
        engine.attach(playerNode)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.connect(playerNode, to: engine.mainMixerNode, format: format)
        startEngine()
    }

    private func startEngine() {
        guard !isEngineRunning else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            isEngineRunning = true
        } catch {
            print("AudioSynthService: engine start failed – \(error)")
        }
    }

    func play(frequency: Double, duration: Double = 0.6) {
        guard isEngineRunning else { return }
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        let channel = buffer.floatChannelData![0]
        let attackFrames = Int(sampleRate * 0.02)
        let releaseFrames = Int(sampleRate * 0.1)
        let totalFrames = Int(frameCount)

        for frame in 0..<totalFrames {
            var envelope: Float = 1.0
            if frame < attackFrames {
                envelope = Float(frame) / Float(attackFrames)
            } else if frame > totalFrames - releaseFrames {
                envelope = Float(totalFrames - frame) / Float(releaseFrames)
            }
            let sample = Float(sin(2.0 * .pi * frequency * Double(frame) / sampleRate))
            channel[frame] = sample * envelope * 0.5
        }

        playerNode.stop()
        playerNode.scheduleBuffer(buffer, completionHandler: nil)
        if !playerNode.isPlaying { playerNode.play() }
    }
}
