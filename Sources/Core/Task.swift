import Foundation

// MARK: - Primitives

/// The four measurement primitives Volume I is built on. Every level is one of
/// these, or a combination of them.
enum Primitive: String, CaseIterable {
    case echo
    case spectrum
    case level
    case decay

    var title: String {
        switch self {
        case .echo: return "Time of flight"
        case .spectrum: return "Resonance"
        case .level: return "Sound level"
        case .decay: return "Decay"
        }
    }

    var button: String {
        switch self {
        case .echo: return "Pulse"
        case .spectrum: return "Sweep"
        case .level: return "Listen"
        case .decay: return "Clap"
        }
    }
}

// MARK: - Task

/// What counts as solved. Kept as data so the level table stays readable and the
/// judging stays in one place.
enum Objective: Equatable {
    case detectEcho
    case distance(target: Double, tolerance: Double)
    case twoWalls(difference: Double, tolerance: Double)
    case peakOrder(count: Int, tolerance: Double)
    case ratio(target: Double, tolerance: Double)
    case bladePass(target: Double, tolerance: Double)
    case speed(target: Double, tolerance: Double)
    case silence(delta: Double)
    case roomVolume(target: Double, tolerance: Double)
    case suite(length: Double, volume: Double, quiet: Double, tolerance: Double)
}

// MARK: - Level

struct Level: Identifiable, Equatable {
    let id: Int
    let name: String
    let primitive: Primitive
    let bug: String
    let place: String
    let era: String
    let task: Objective
    let minutes: Double
    let fieldLabel: String
    let fieldUnit: String
    let toleranceNote: String
    let hints: [String]

    var fileNumber: String { String(format: "%02d", id) }
}

// MARK: - Judging

enum Judge {
    static func median(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let s = values.sorted()
        let mid = s.count / 2
        return s.count % 2 == 0 ? (s[mid - 1] + s[mid]) / 2 : s[mid]
    }

    /// `readings` are in the unit the level's field label names. Levels that
    /// only need the player to have observed something are satisfied by a
    /// single successful capture.
    static func satisfied(_ task: Objective, readings: [Double]) -> Bool {
        guard let last = readings.last else { return false }
        switch task {
        case .detectEcho:
            return true

        case let .distance(target, tolerance):
            return readings.count >= 3 && abs(median(readings) - target) <= tolerance

        case let .twoWalls(difference, tolerance):
            guard readings.count >= 2 else { return false }
            return abs(abs(readings[0] - readings[1]) - difference) <= tolerance

        case let .peakOrder(count, tolerance):
            guard readings.count >= count else { return false }
            let taken = Array(readings.suffix(count))
            let sorted = taken.sorted()
            let ascending = taken == sorted
            guard ascending else { return false }
            for i in 1..<taken.count where taken[i] - taken[i - 1] < tolerance {
                return false
            }
            return true

        case let .ratio(target, tolerance):
            guard readings.count >= 2, readings[0] > 0 else { return false }
            return abs(readings[1] / readings[0] - target) <= tolerance

        case let .bladePass(target, tolerance):
            return abs(last - target) <= target * tolerance

        case let .speed(target, tolerance):
            return readings.count >= 2 && abs(last - target) <= target * tolerance

        case let .silence(delta):
            return last <= -delta

        case let .roomVolume(target, tolerance):
            return readings.count >= 2 && abs(median(readings) - target) <= target * tolerance

        case let .suite(length, volume, quiet, tolerance):
            guard readings.count >= 3 else { return false }
            return abs(readings[0] - length) <= length * tolerance
                && abs(readings[1] - volume) <= volume * tolerance
                && readings[2] <= -quiet
        }
    }

    /// How far the player is from the target, 0...1, for the "close" feedback.
    static func progress(_ task: Objective, readings: [Double]) -> Double? {
        guard let last = readings.last else { return nil }
        switch task {
        case let .distance(target, tolerance):
            return max(0, 1 - abs(last - target) / (tolerance * 3))
        case let .roomVolume(target, tolerance):
            return max(0, 1 - abs(last - target) / (target * tolerance * 3))
        case let .bladePass(target, tolerance):
            return max(0, 1 - abs(last - target) / (target * tolerance * 3))
        default:
            return nil
        }
    }
}
