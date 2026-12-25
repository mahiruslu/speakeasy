import AVFoundation
import Foundation

public enum AudioRecorderError: Error, LocalizedError {
    case noInputDevice

    public var errorDescription: String? {
        switch self {
        case .noInputDevice: return AppLanguage.pick("Mikrofon bulunamadı", "No microphone found")
        }
    }
}

public final class AudioRecorder {
    public static let sampleRate: Double = 16_000
    private static let tapBufferSize: AVAudioFrameCount = 4_096
    private static let conversionHeadroom: AVAudioFrameCount = 1_024

    private var engine = AVAudioEngine()
    private let targetFormat = AVAudioFormat(
        commonFormat: .pcmFormatFloat32,
        sampleRate: AudioRecorder.sampleRate,
        channels: 1,
        interleaved: false
    )!
    private let lock = NSLock()
    private var samples: [Float] = []
    private var converter: AVAudioConverter?

    public init() {}

    public static func requestMicrophoneAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .audio)
        default: return false
        }
    }

    public func start() throws {
        lock.lock()
        samples = []
        lock.unlock()
        converter = nil
        // A reused engine can keep reporting the format of a device that is no longer selected.
        engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard Self.isUsable(sampleRate: format.sampleRate, channelCount: format.channelCount) else {
            throw AudioRecorderError.noInputDevice
        }
        input.installTap(onBus: 0, bufferSize: Self.tapBufferSize, format: nil) { [weak self] buffer, _ in
            self?.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            // Installing a second tap on the same bus raises an exception Swift cannot catch.
            input.removeTap(onBus: 0)
            throw error
        }
    }

    public func stop() -> [Float] {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        return recordedSamples
    }

    var recordedSamples: [Float] {
        lock.lock()
        defer { lock.unlock() }
        return samples
    }

    static func isUsable(sampleRate: Double, channelCount: AVAudioChannelCount) -> Bool {
        sampleRate > 0 && channelCount > 0
    }

    func append(_ buffer: AVAudioPCMBuffer) {
        if converter?.inputFormat != buffer.format {
            converter = AVAudioConverter(from: buffer.format, to: targetFormat)
        }
        guard let converter else { return }
        let ratio = targetFormat.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + Self.conversionHeadroom
        guard let output = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: capacity) else { return }
        var didProvideInput = false
        var conversionError: NSError?
        converter.convert(to: output, error: &conversionError) { _, status in
            if didProvideInput {
                status.pointee = .noDataNow
                return nil
            }
            didProvideInput = true
            status.pointee = .haveData
            return buffer
        }
        guard conversionError == nil, let channel = output.floatChannelData?[0] else { return }
        let chunk = Array(UnsafeBufferPointer(start: channel, count: Int(output.frameLength)))
        lock.lock()
        samples.append(contentsOf: chunk)
        lock.unlock()
    }
}
