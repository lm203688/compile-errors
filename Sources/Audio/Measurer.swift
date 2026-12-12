import Foundation
import SwiftUI

// MARK: - Measurer
//
// One instance per level attempt. It owns the capture sequence, keeps the
// readings, and asks Judge whether the file can be closed. All the physics is
// in DSP.swift; this file only decides what to do next.

@MainActor
final class Measurer: ObservableObject {

    @Published private(set) var readings: [Double] = []
    @Published private(set) var status: String = ""
    @Published private(set) var detail: String = ""
    @Published private(set) var busy: Bool = false
    @Published private(set) var solved: Bool = false
    @Published private(set) var live: Double = 0
    @Published private(set) var liveOn: Bool = false
    @Published private(set) var stage: Int = 0
    @Published private(set) var armed: Bool = false

    let level: Level
    private let hub = AudioHub.shared
    private var liveTask: Task<Void, Never>?
    private var ambient: Double?

    init(level: Level) {
        self.level = level
        self.status = level.hints.first ?? ""
    }

    deinit {
        liveTask?.cancel()
    }

    // MARK: Entry

    func begin() async {
        guard !hub.running else { return }
        guard await hub.ensurePermission() else {
            status = "The microphone is not available. Check Settings, then try again."
            return
        }
        if !hub.start() {
            status = "The microphone is not available. Check Settings, then try again."
        }
    }

    var minutesFormatted: String {
        String(format: "%.0f", level.minutes)
    }

    func pause() {
        liveTask?.cancel()
        liveTask = nil
        liveOn = false
        armed = false
        busy = false
    }

    func reset() {
        liveTask?.cancel()
        liveTask = nil
        readings = []
        solved = false
        busy = false
        liveOn = false
        stage = 0
        ambient = nil
        armed = false
        live = 0
        detail = ""
        status = level.hints.first ?? ""
    }

    var actionTitle: String {
        if solved { return "Filed" }
        switch level.task {
        case .detectEcho, .distance:
            return "Pulse"
        case .twoWalls:
            return stage == 1 ? "Pulse the second face" : "Pulse"
        case .peakOrder:
            return readings.count == 0 ? "Sweep" : "Sweep next"
        case .ratio:
            return readings.count == 0 ? "Sweep empty" : "Sweep filled"
        case .bladePass:
            return armed ? "Listening…" : "Listen"
        case .speed:
            return armed ? "Trap armed" : "Arm the trap"
        case .silence:
            return ambient == nil ? "Start here" : (liveOn ? "Hold still" : "Keep listening")
        case .roomVolume:
            return "Clap"
        case .suite:
            switch stage {
            case 0: return "Pulse"
            case 1: return "Clap"
            default: return ambient == nil ? "Start here" : "Keep listening"
            }
        }
    }

    var fieldValue: String {
        guard let last = readings.last else { return "—" }
        switch level.task {
        case .detectEcho:
            return "yes"
        case .silence, .suite:
            return String(format: "%+.1f", last)
        default:
            return String(format: "%.2f", last)
        }
    }

    // MARK: Act

    func act() async {
        guard !busy, !solved else { return }
        await begin()
        guard hub.running else { return }
        busy = true
        defer { busy = false }

        switch level.task {
        case .detectEcho:
            await pulse(detectOnly: true)
        case .distance:
            await pulse(detectOnly: false)
        case .twoWalls:
            await pulse(detectOnly: false)
            if readings.count == 1 {
                stage = 1
                status = "Turn around. Keep the phone at the same height, and pulse the other face."
            }
        case .peakOrder:
            await sweep()
        case .ratio:
            await sweep()
            if readings.count == 1 {
                status = "Now fill it. Sweep again when the water has settled."
            }
        case .bladePass:
            await listenForBladePass()
        case .speed:
            await runSpeedTrap()
        case .silence:
            if liveOn { stopLive() } else { startLive(mode: .quietest) }
        case .roomVolume:
            await clap()
        case .suite:
            await suiteStep()
        }

        check()
    }

    // MARK: Steps

    private func pulse(detectOnly: Bool) async {
        var signal = await hub.capture(play: EchoRanger.ultrasonicSweep(sampleRate: hub.sampleRate),
                                       seconds: 0.30,
                                       wait: 0.34)
        var echo = EchoRanger.analyse(signal, sampleRate: hub.sampleRate)

        if echo == nil {
            // Silent degrade: the audible burst, same maths.
            signal = await hub.capture(play: EchoRanger.clickBurst(sampleRate: hub.sampleRate),
                                       seconds: 0.30,
                                       wait: 0.34)
            echo = EchoRanger.analyse(signal, sampleRate: hub.sampleRate)
        }

        guard let result = echo else {
            status = "Nothing came back. Move closer to a hard flat surface and try again."
            return
        }

        if detectOnly {
            readings.append(result.distance)
            detail = String(format: "Return at %.1f m · confidence %.0f%%", result.distance, result.confidence * 100)
            status = "That is the wall. It took \(String(format: "%.1f", result.distance)) metres to get there and back once."
            return
        }

        readings.append(result.distance)
        detail = String(format: "%.2f m · confidence %.0f%%", result.distance, result.confidence * 100)
        status = readings.count < 3
            ? "Take it again from the same spot. Two more."
            : "Three readings. The middle one is the answer."
    }

    private func sweep() async {
        let sweep = EchoRanger.logSweep(sampleRate: hub.sampleRate, f0: 180, f1: 1200, duration: 0.55)
        let signal = await hub.capture(play: sweep, seconds: 0.80, wait: 0.85)
        let spectrum = FFT.magnitude(signal, sampleRate: hub.sampleRate)
        guard let peak = FFT.peak(freqs: spectrum.freqs, mags: spectrum.mags, low: 150, high: 1300) else {
            status = "No peak in that range. Hold the phone closer to the opening."
            return
        }
        readings.append(peak.freq)
        detail = String(format: "%.1f Hz", peak.freq)
        status = readings.count < requiredPeaks
            ? "Logged \(String(format: "%.0f", peak.freq)) Hz. Go to the next container."
            : "All peaks logged."
    }

    private var requiredPeaks: Int {
        switch level.task {
        case let .peakOrder(count, _): return count
        case .ratio: return 2
        default: return 1
        }
    }

    private func listenForBladePass() async {
        armed = true
        status = "Hold the phone near the grille. Do not move it while it listens."
        let signal = await hub.record(seconds: 4.0)
        armed = false
        let spectrum = FFT.magnitude(signal, sampleRate: hub.sampleRate)
        guard let peak = FFT.peak(freqs: spectrum.freqs, mags: spectrum.mags, low: 20, high: 320) else {
            status = "Nothing periodic in that range. Move closer, or try a fan with more blades."
            return
        }
        readings.append(peak.freq)
        detail = String(format: "%.1f Hz", peak.freq)
        status = "One number, repeating. That is the wheel."
    }

    private func runSpeedTrap() async {
        armed = true
        status = "Roll it now, straight at the far wall."
        var samples: [Double] = []
        let sweep = EchoRanger.ultrasonicSweep(sampleRate: hub.sampleRate)
        for _ in 0..<10 {
            let signal = await hub.capture(play: sweep, seconds: 0.12, wait: 0.16)
            if let echo = EchoRanger.analyse(signal, sampleRate: hub.sampleRate, maxDistance: 8) {
                samples.append(echo.distance)
            }
        }
        armed = false
        guard samples.count >= 4 else {
            status = "Too few returns. Roll it slower, or closer to the beam."
            return
        }
        let first = samples.prefix(2).reduce(0, +) / 2
        let last = samples.suffix(2).reduce(0, +) / 2
        let seconds = Double(samples.count - 1) * 0.16
        let speed = abs(first - last) / seconds
        readings.append(speed)
        detail = String(format: "%.2f m/s", speed)
        status = "Distance fell from \(String(format: "%.2f", first)) to \(String(format: "%.2f", last)) metres."
    }

    private func clap() async {
        armed = true
        status = "Clap once, now."
        let signal = await hub.record(seconds: 1.8)
        armed = false
        guard let result = DecayMeter.analyse(signal, sampleRate: hub.sampleRate) else {
            status = "No decay found. Clap harder, and turn away from soft furniture."
            return
        }
        readings.append(result.volume)
        detail = String(format: "RT60 %.2f s", result.rt60)
        status = "The room forgot the clap in \(String(format: "%.2f", result.rt60)) seconds."
    }

    private enum LiveMode { case quietest, suiteQuiet }

    private var liveMode: LiveMode = .quietest

    private func startLive(mode: LiveMode) {
        liveMode = mode
        liveOn = true
        if ambient == nil {
            status = "Hold still for a moment. This is the reference."
        } else {
            status = "Walk. The number follows you."
        }
        liveTask?.cancel()
        liveTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                let signal = await AudioHub.shared.record(seconds: 0.20)
                let level = LevelMeter.spl(signal)
                await MainActor.run {
                    if self.ambient == nil {
                        self.ambient = level
                        self.status = "Reference \(String(format: "%.0f", level)) dB. Now go and find somewhere quieter."
                    }
                    self.live = level
                    if let base = self.ambient {
                        self.detail = String(format: "%+.1f dB from the reference", level - base)
                    }
                }
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
    }

    private func stopLive() {
        liveTask?.cancel()
        liveTask = nil
        liveOn = false
        guard let base = ambient else { return }
        let delta = live - base
        switch liveMode {
        case .quietest:
            readings = [delta]
        case .suiteQuiet:
            readings.append(delta)
        }
        detail = String(format: "%+.1f dB", delta)
        status = delta <= -6
            ? "Six decibels down. This is the quietest place in the room."
            : "Not six down yet. Keep going — corners, doorways, behind furniture."
    }

    private func suiteStep() async {
        switch stage {
        case 0:
            await pulse(detectOnly: false)
            if readings.count >= 3 {
                readings = [Judge.median(readings)]
                stage = 1
                status = "Length recorded. Now the volume: clap once."
            }
        case 1:
            await clapForSuite()
            if readings.count >= 2 {
                readings = [readings[0], readings[1]]
                stage = 2
                status = "Volume recorded. Last one: find the quietest point."
            }
        default:
            if liveOn { stopLive() } else { startLive(mode: .suiteQuiet) }
        }
    }

    private func clapForSuite() async {
        armed = true
        status = "Clap once, now."
        let signal = await hub.record(seconds: 1.8)
        armed = false
        guard let result = DecayMeter.analyse(signal, sampleRate: hub.sampleRate) else {
            status = "No decay found. Clap harder."
            return
        }
        readings.append(result.volume)
        detail = String(format: "RT60 %.2f s", result.rt60)
        status = "Clapped. One more for the median."
    }

    // MARK: Demo trace
    //
    // The Simulator has no audio input, so a review recording made there can
    // never hear a room. `--demo` synthesises the readings a real room would
    // have returned, keeps them labelled, and leaves the judging untouched.

    static var demoRequested: Bool {
        ProcessInfo.processInfo.arguments.contains("--demo")
            || ProcessInfo.processInfo.environment["CE_DEMO"] == "1"
    }

    var isDemo: Bool { Self.demoRequested }

    func actDemo() {
        guard !solved else { return }
        let value: Double
        switch level.task {
        case .detectEcho: value = 0.9
        case let .distance(target, _): value = target
        case let .twoWalls(difference, _): value = readings.isEmpty ? 1.10 : 1.10 + difference
        case .peakOrder: value = 380 + Double(readings.count) * 340
        case let .ratio(target, _): value = readings.isEmpty ? 420 : 420 * target
        case let .bladePass(target, _): value = target
        case let .speed(target, _): value = target
        case .silence: value = -16
        case let .roomVolume(target, _): value = target
        case .suite: value = readings.isEmpty ? 1.20 : (readings.count == 1 ? 60.0 : -16.0)
        }
        readings.append(value)
        detail = "demo trace · synthetic signal"
        status = "Demo trace. The Simulator cannot hear the room."
        check()
    }

    private func check() {
        guard Judge.satisfied(level.task, readings: readings) else { return }
        solved = true
        liveTask?.cancel()
        liveOn = false
        status = "File closed."
    }
}

// MARK: - Helpers

extension EchoRanger {
    /// Log sweep used for cavity resonance. Flat in energy per octave, so a
    /// resonance shows up as a bump rather than as the sweep itself.
    static func logSweep(sampleRate: Double, f0: Double, f1: Double, duration: Double) -> [Float] {
        let n = max(64, Int(duration * sampleRate))
        var out = [Float](repeating: 0, count: n)
        let ratio = f1 / f0
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / Double(n)
            let f = f0 * pow(ratio, t)
            phase += 2 * Double.pi * f / sampleRate
            let fade = min(1.0, min(t / 0.02, (1 - t) / 0.02))
            out[i] = Float(sin(phase) * max(0, fade))
        }
        return out
    }
}
