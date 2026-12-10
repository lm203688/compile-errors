import Foundation

// MARK: - FFT
//
// Radix-2 in place. Deliberately hand written: the app needs a magnitude
// spectrum and nothing else, and pulling in Accelerate for it would add a
// framework dependency for forty lines of arithmetic.

enum FFT {

    static func magnitude(_ input: [Float], sampleRate: Double) -> (freqs: [Double], mags: [Double]) {
        guard input.count > 8 else { return ([], []) }

        var n = 1
        while n < input.count { n <<= 1 }
        n = min(n, 1 << 18)

        var re = [Double](repeating: 0, count: n)
        var im = [Double](repeating: 0, count: n)

        let count = min(input.count, n)
        let denominator = Double(max(1, count - 1))
        for i in 0..<count {
            let window = 0.5 - 0.5 * cos(2 * Double.pi * Double(i) / denominator)
            re[i] = Double(input[i]) * window
        }

        var j = 0
        for i in 1..<n {
            var bit = n >> 1
            while j & bit != 0 {
                j ^= bit
                bit >>= 1
            }
            j |= bit
            if i < j {
                re.swapAt(i, j)
                im.swapAt(i, j)
            }
        }

        var length = 2
        while length <= n {
            let angle = -2 * Double.pi / Double(length)
            let wr = cos(angle)
            let wi = sin(angle)
            var start = 0
            while start < n {
                var curR = 1.0
                var curI = 0.0
                let half = length / 2
                for k in 0..<half {
                    let ur = re[start + k]
                    let ui = im[start + k]
                    let xr = re[start + k + half]
                    let xi = im[start + k + half]
                    let vr = xr * curR - xi * curI
                    let vi = xr * curI + xi * curR
                    re[start + k] = ur + vr
                    im[start + k] = ui + vi
                    re[start + k + half] = ur - vr
                    im[start + k + half] = ui - vi
                    let nextR = curR * wr - curI * wi
                    curI = curR * wi + curI * wr
                    curR = nextR
                }
                start += length
            }
            length <<= 1
        }

        let half = n / 2
        var freqs = [Double](repeating: 0, count: half)
        var mags = [Double](repeating: 0, count: half)
        let binHz = sampleRate / Double(n)
        for i in 0..<half {
            freqs[i] = Double(i) * binHz
            mags[i] = (re[i] * re[i] + im[i] * im[i]).squareRoot()
        }
        return (freqs, mags)
    }

    /// Highest bin inside a band, refined with a parabolic fit so the answer is
    /// not quantised to the bin width.
    static func peak(freqs: [Double], mags: [Double], low: Double, high: Double) -> (freq: Double, level: Double)? {
        guard mags.count > 2 else { return nil }
        var best = -1
        var bestLevel = 0.0
        for i in 1..<(mags.count - 1) {
            let f = freqs[i]
            guard f >= low, f <= high else { continue }
            if mags[i] > bestLevel {
                bestLevel = mags[i]
                best = i
            }
        }
        guard best > 0, bestLevel > 0 else { return nil }
        let a = mags[best - 1]
        let b = mags[best]
        let c = mags[best + 1]
        let denominator = a - 2 * b + c
        let offset = denominator == 0 ? 0 : 0.5 * (a - c) / denominator
        let step = freqs.count > 1 ? freqs[1] - freqs[0] : 0
        return (freqs[best] + offset * step, bestLevel)
    }
}

// MARK: - Echo ranging

struct Echo {
    let distance: Double
    let confidence: Double
}

enum EchoRanger {

    static let speedOfSound = 343.0

    /// 17.5–19.5 kHz. Above speech, above most room noise, and still inside what
    /// the speaker and microphone can do.
    static func ultrasonicSweep(sampleRate: Double,
                                f0: Double = 17500,
                                f1: Double = 19500,
                                duration: Double = 0.012) -> [Float] {
        let n = max(16, Int(duration * sampleRate))
        var out = [Float](repeating: 0, count: n)
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / Double(n)
            let f = f0 + (f1 - f0) * t
            phase += 2 * Double.pi * f / sampleRate
            let window = 0.5 - 0.5 * cos(2 * Double.pi * t)
            out[i] = Float(sin(phase) * window)
        }
        return out
    }

    /// Audible fallback: a short burst at 3.5 kHz, which every iPhone speaker
    /// reproduces well. Used when the ultrasonic sweep returns nothing.
    static func clickBurst(sampleRate: Double, frequency: Double = 3500, duration: Double = 0.0018) -> [Float] {
        let n = max(8, Int(duration * sampleRate))
        var out = [Float](repeating: 0, count: n)
        for i in 0..<n {
            let t = Double(i) / Double(n)
            let window = 0.5 - 0.5 * cos(2 * Double.pi * t)
            out[i] = Float(sin(2 * Double.pi * frequency * Double(i) / sampleRate) * window)
        }
        return out
    }

    /// Time zero is the direct arrival, not the moment playback started. That
    /// cancels the output and input latency of the device without any
    /// calibration step.
    static func analyse(_ signal: [Float],
                        sampleRate: Double,
                        guardTime: Double = 0.0025,
                        maxDistance: Double = 15,
                        threshold: Float = 0.02) -> Echo? {
        guard signal.count > 256, sampleRate > 0 else { return nil }

        let envelope = self.envelope(signal, sampleRate: sampleRate)
        guard let peak = envelope.max(), peak > 0.001 else { return nil }
        guard let direct = envelope.firstIndex(of: peak) else { return nil }

        let guardSamples = Int(guardTime * sampleRate)
        let start = direct + guardSamples
        let far = min(envelope.count - 2, direct + Int((2 * maxDistance / speedOfSound) * sampleRate))
        guard start < far else { return nil }

        var echoIndex = -1
        var echoValue: Float = 0
        for i in start..<far where envelope[i] > echoValue {
            echoValue = envelope[i]
            echoIndex = i
        }
        guard echoIndex > 0, echoValue > peak * threshold else { return nil }

        // Sub-sample refinement on the envelope.
        let a = Double(envelope[echoIndex - 1])
        let b = Double(envelope[echoIndex])
        let c = Double(envelope[echoIndex + 1])
        let denominator = a - 2 * b + c
        let offset = denominator == 0 ? 0 : 0.5 * (a - c) / denominator

        let deltaSeconds = (Double(echoIndex - direct) + offset) / sampleRate
        let distance = deltaSeconds * speedOfSound / 2
        guard distance > 0.05 else { return nil }
        return Echo(distance: distance, confidence: Double(echoValue / peak))
    }

    static func envelope(_ signal: [Float], sampleRate: Double) -> [Float] {
        let window = max(1, Int(0.0003 * sampleRate))
        var out = [Float](repeating: 0, count: signal.count)
        var i = 0
        while i < signal.count {
            let upper = min(signal.count, i + window)
            var value: Float = 0
            for k in i..<upper {
                let v = abs(signal[k])
                if v > value { value = v }
            }
            for k in i..<upper { out[k] = value }
            i = upper
        }
        return out
    }
}

// MARK: - Level meter

enum LevelMeter {

    static func dbfs(_ signal: [Float]) -> Double {
        guard !signal.isEmpty else { return -120 }
        var sum = 0.0
        for v in signal {
            let d = Double(v)
            sum += d * d
        }
        let rms = (sum / Double(signal.count)).squareRoot()
        guard rms > 0 else { return -120 }
        return 20 * log10(rms)
    }

    /// dBFS to an approximate dB SPL. The offset is a calibration constant, not
    /// physics: only differences between two places are ever judged.
    static func spl(_ signal: [Float]) -> Double {
        return dbfs(signal) + 100
    }
}

// MARK: - Decay

struct DecayResult {
    let rt60: Double
    let volume: Double
}

enum DecayMeter {

    /// Sabine, with one calibrated constant standing in for the absorption of a
    /// normally furnished room: V ≈ RT60 × 55.
    static let volumeConstant = 55.0

    static func analyse(_ signal: [Float], sampleRate: Double) -> DecayResult? {
        guard signal.count > Int(0.4 * sampleRate) else { return nil }
        let envelope = EchoRanger.envelope(signal, sampleRate: sampleRate)
        guard let peak = envelope.max(), peak > 0.01 else { return nil }
        guard let onset = envelope.firstIndex(of: peak) else { return nil }

        let block = max(1, Int(0.01 * sampleRate))
        var times: [Double] = []
        var levels: [Double] = []
        var index = onset
        while index + block < envelope.count {
            var sum = 0.0
            for k in index..<(index + block) {
                let d = Double(envelope[k])
                sum += d * d
            }
            let rms = (sum / Double(block)).squareRoot()
            let db = rms > 0 ? 20 * log10(rms / Double(peak)) : -120
            times.append(Double(index - onset) / sampleRate)
            levels.append(db)
            index += block
        }
        guard levels.count > 6 else { return nil }

        var t1: Double?
        var t2: Double?
        for i in 0..<levels.count {
            if t1 == nil, levels[i] <= -5 { t1 = times[i] }
            if t2 == nil, levels[i] <= -25 { t2 = times[i]; break }
        }
        guard let start = t1, let end = t2, end > start else { return nil }

        let slope = 20.0 / (end - start)      // dB per second, positive
        guard slope > 4 else { return nil }
        let rt60 = 60.0 / slope
        guard rt60 > 0.05, rt60 < 6 else { return nil }
        return DecayResult(rt60: rt60, volume: rt60 * volumeConstant)
    }
}
