import Foundation
import AVFoundation

// MARK: - Audio hub
//
// One engine, one session. Everything in Volume I is built on this: the phone
// plays a sound, listens to it come back, and does arithmetic on the difference.
// The measurement is mono at the hardware sample rate; nothing is resampled.

final class AudioHub {

    static let shared = AudioHub()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let lock = NSLock()
    private var ring: [Float] = []
    private var written: Int = 0
    private var tapInstalled = false
    private var playerAttached = false
    private var permissionChecked = false

    private(set) var sampleRate: Double = 48000
    private(set) var running = false
    private(set) var lastError: String?

    // MARK: Lifecycle

    /// Ask for the microphone before the engine is touched.
    ///
    /// Querying `inputNode.inputFormat(forBus:)` or installing a tap while the
    /// record permission is still undecided hands back a zero-rate format, and
    /// AVFoundation answers that with an Objective-C exception — a crash that
    /// `try` cannot catch. So permission comes first, always.
    func ensurePermission() async -> Bool {
        if permissionChecked && running { return true }
        if hasRecordPermission { permissionChecked = true; return true }
        permissionChecked = true
        let granted = await AVAudioApplication.requestRecordPermission()
        return granted
    }

    private var hasRecordPermission: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    @discardableResult
    func start() -> Bool {
        if running { return true }
        guard hasRecordPermission else {
            lastError = "Microphone permission has not been granted."
            running = false
            return false
        }
        do {
            let session = AVAudioSession.sharedInstance()
            // .measurement turns off the voice processing that would otherwise
            // gate the high band and make every echo sound like a phone call.
            try session.setCategory(.playAndRecord,
                                    mode: .measurement,
                                    options: [.defaultToSpeaker, .mixWithOthers])
            try session.setPreferredSampleRate(48000)
            try session.setPreferredIOBufferDuration(0.005)
            try session.setActive(true)

            let input = engine.inputNode
            let format = input.inputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                lastError = "The microphone is not ready yet."
                running = false
                return false
            }
            sampleRate = format.sampleRate

            // Attaching the same node twice is another exception, not an error.
            if !playerAttached {
                engine.attach(player)
                playerAttached = true
            }
            engine.disconnectNodeOutput(player)
            engine.connect(player, to: engine.mainMixerNode, format: nil)

            if !tapInstalled {
                input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                    guard let self,
                          let channel = buffer.floatChannelData?[0] else { return }
                    let count = Int(buffer.frameLength)
                    let samples = Array(UnsafeBufferPointer(start: channel, count: count))
                    self.append(samples)
                }
                tapInstalled = true
            }

            engine.prepare()
            try engine.start()
            player.play()
            running = true
            lastError = nil
            return true
        } catch {
            lastError = error.localizedDescription
            running = false
            return false
        }
    }

    func stop() {
        guard running else { return }
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        player.stop()
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        running = false
        lock.lock(); ring.removeAll(); written = 0; lock.unlock()
    }

    // MARK: Ring buffer

    private func append(_ samples: [Float]) {
        lock.lock()
        ring.append(contentsOf: samples)
        written += samples.count
        let limit = Int(sampleRate * 8)
        if ring.count > limit {
            ring.removeFirst(ring.count - limit)
        }
        lock.unlock()
    }

    /// Absolute sample index of the write head. Take one of these before
    /// playing, then ask for the slice that follows it.
    func mark() -> Int {
        lock.lock(); defer { lock.unlock() }
        return written
    }

    func slice(from mark: Int, seconds: Double) -> [Float] {
        lock.lock(); defer { lock.unlock() }
        let elapsed = written - mark
        guard elapsed > 0 else { return [] }
        let start = ring.count - elapsed
        guard start >= 0 else { return [] }
        let available = ring.count - start
        let wanted = min(available, Int(seconds * sampleRate))
        guard wanted > 0 else { return [] }
        return Array(ring[start..<(start + wanted)])
    }

    // MARK: Playback

    func play(_ samples: [Float], gain: Float = 0.95) {
        guard running, !samples.isEmpty else { return }
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format,
                                            frameCapacity: AVAudioFrameCount(samples.count)) else { return }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        if let destination = buffer.floatChannelData?[0] {
            for index in 0..<samples.count {
                destination[index] = samples[index] * gain
            }
        }
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    /// Convenience: mark, play, wait, hand back what came in.
    func capture(play samples: [Float], seconds: Double, wait: Double) async -> [Float] {
        let start = mark()
        play(samples)
        let nanoseconds = UInt64(max(0.02, wait) * 1_000_000_000)
        try? await Task.sleep(nanoseconds: nanoseconds)
        return slice(from: start, seconds: seconds)
    }

    func record(seconds: Double) async -> [Float] {
        let start = mark()
        try? await Task.sleep(nanoseconds: UInt64(max(0.05, seconds) * 1_000_000_000))
        return slice(from: start, seconds: seconds)
    }
}
