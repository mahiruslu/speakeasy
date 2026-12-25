import AVFoundation
@testable import DictationKit
import XCTest

final class AudioRecorderTests: XCTestCase {
    func testMissingInputDeviceFormatIsRejected() {
        XCTAssertFalse(AudioRecorder.isUsable(sampleRate: 0, channelCount: 1))
        XCTAssertFalse(AudioRecorder.isUsable(sampleRate: 48_000, channelCount: 0))
        XCTAssertTrue(AudioRecorder.isUsable(sampleRate: 48_000, channelCount: 1))
    }

    func testBuffersAreConvertedWhenDeviceFormatChanges() throws {
        let recorder = AudioRecorder()
        recorder.append(try makeBuffer(sampleRate: 48_000, seconds: 0.5))
        recorder.append(try makeBuffer(sampleRate: 44_100, seconds: 0.5))
        // One second in total, minus what the resampler keeps in its filter.
        XCTAssertEqual(Double(recorder.recordedSamples.count), AudioRecorder.sampleRate, accuracy: 800)
    }

    func testLevelFollowsLoudness() {
        XCTAssertEqual(AudioRecorder.level(of: []), 0)
        XCTAssertEqual(AudioRecorder.level(of: [0, 0]), 0)
        XCTAssertEqual(AudioRecorder.level(of: [1, -1]), 1)
        XCTAssertEqual(AudioRecorder.level(of: [0.05, -0.05]), 0.48, accuracy: 0.01)
    }

    private func makeBuffer(sampleRate: Double, seconds: Double) throws -> AVAudioPCMBuffer {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1))
        let frames = AVAudioFrameCount(sampleRate * seconds)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        return buffer
    }
}
