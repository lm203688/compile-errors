import Foundation

// MARK: - The twelve files of Volume I

enum Levels {

    static let all: [Level] = [
        Level(
            id: 1,
            name: "First Echo",
            primitive: .echo,
            bug: "BUG#0001",
            place: "Old Babylon",
            era: "c. 1750 BCE",
            task: .detectEcho,
            minutes: 1.5,
            fieldLabel: "Echo",
            fieldUnit: "detected",
            toleranceNote: "No target. Only the timeline matters.",
            hints: [
                "Something is coming back after the sound you made.",
                "Hold the phone so the microphone and the speaker both face a hard surface.",
                "Press Pulse. A spike appears, then a second, smaller one. That second one is the wall."
            ]
        ),
        Level(
            id: 2,
            name: "One Meter",
            primitive: .echo,
            bug: "BUG#0012",
            place: "Rome",
            era: "15 March, 44 BCE",
            task: .distance(target: 1.00, tolerance: 0.15),
            minutes: 2.5,
            fieldLabel: "Distance to surface",
            fieldUnit: "m",
            toleranceNote: "1.00 m ± 0.15",
            hints: [
                "The second spike is a distance now, not just an arrival.",
                "Aim at a flat wall, not at furniture or cloth.",
                "Take three pulses. The middle reading is the one that counts."
            ]
        ),
        Level(
            id: 3,
            name: "The Long Wall",
            primitive: .echo,
            bug: "BUG#0018",
            place: "Constantinople",
            era: "1453",
            task: .distance(target: 3.00, tolerance: 0.20),
            minutes: 3.0,
            fieldLabel: "Distance to far wall",
            fieldUnit: "m",
            toleranceNote: "3.00 m ± 0.20",
            hints: [
                "Your room may not be three metres deep. That is the level.",
                "Walk out into the corridor or the stairwell. Take the instrument with you.",
                "Face the far end, keep the phone level, and pulse from a fixed spot."
            ]
        ),
        Level(
            id: 4,
            name: "Two Walls",
            primitive: .echo,
            bug: "BUG#0023",
            place: "Florence",
            era: "1478",
            task: .twoWalls(difference: 0.50, tolerance: 0.15),
            minutes: 4.0,
            fieldLabel: "Difference between faces",
            fieldUnit: "m",
            toleranceNote: "0.50 m ± 0.15",
            hints: [
                "Two faces, one distance between them. The instrument measures the gap, not the walls.",
                "Pulse one wall, then turn and pulse the other. Keep the phone at the same height.",
                "The two readings are subtracted. You need one of them before you turn."
            ]
        ),
        Level(
            id: 5,
            name: "Bottle Note",
            primitive: .spectrum,
            bug: "BUG#0092",
            place: "Copenhagen",
            era: "1941",
            task: .peakOrder(count: 3, tolerance: 5),
            minutes: 4.0,
            fieldLabel: "Peak",
            fieldUnit: "Hz",
            toleranceNote: "Three peaks, ascending",
            hints: [
                "Each container answers at one frequency and no other.",
                "Hold the phone over the mouth of the container and sweep.",
                "Sweep all three, smallest first. The order is what is being checked."
            ]
        ),
        Level(
            id: 6,
            name: "Tuning",
            primitive: .spectrum,
            bug: "BUG#0031",
            place: "London",
            era: "1666",
            task: .ratio(target: 1.40, tolerance: 0.15),
            minutes: 3.0,
            fieldLabel: "Filled over empty",
            fieldUnit: "ratio",
            toleranceNote: "1.40 ± 0.15",
            hints: [
                "Air is the thing being counted. Less air, higher note.",
                "Sweep the container empty, note the number, then fill it and sweep again.",
                "Filled over empty. About one and a half, if you leave half the air in."
            ]
        ),
        Level(
            id: 7,
            name: "Doppler",
            primitive: .spectrum,
            bug: "BUG#0063",
            place: "Sarajevo",
            era: "28 June, 1914",
            task: .bladePass(target: 120, tolerance: 0.05),
            minutes: 4.0,
            fieldLabel: "Blade rate",
            fieldUnit: "Hz",
            toleranceNote: "120 Hz ± 5%",
            hints: [
                "A fan is a wheel with a number on it. Listen to the number.",
                "Bring the phone close to the grille and listen for four seconds.",
                "The peak you want is the low one, not the hum of the motor."
            ]
        ),
        Level(
            id: 8,
            name: "Speed Trap",
            primitive: .echo,
            bug: "BUG#0084",
            place: "Kola Inlet",
            era: "27 October, 1962",
            task: .speed(target: 0.6, tolerance: 0.10),
            minutes: 4.5,
            fieldLabel: "Speed",
            fieldUnit: "m/s",
            toleranceNote: "0.60 m/s ± 10%",
            hints: [
                "Distance, taken many times in a row, is a speed.",
                "Roll something across the floor towards the far wall while the trap is armed.",
                "The object has to stay inside the beam for the whole run."
            ]
        ),
        Level(
            id: 9,
            name: "Silence Map",
            primitive: .level,
            bug: "BUG#0160",
            place: "Serpukhov-15",
            era: "26 September, 1983",
            task: .silence(delta: 6),
            minutes: 4.0,
            fieldLabel: "Below the room",
            fieldUnit: "dB",
            toleranceNote: "6 dB quieter than where you started",
            hints: [
                "The quietest place in a room is almost never where you are standing.",
                "Start the reading where you stand, then walk. The number follows you.",
                "Corners, doorways and soft furniture all read lower. Hold still when it drops."
            ]
        ),
        Level(
            id: 10,
            name: "Clap Room",
            primitive: .decay,
            bug: "BUG#0113",
            place: "Marseille",
            era: "1720",
            task: .roomVolume(target: 45, tolerance: 0.15),
            minutes: 3.5,
            fieldLabel: "Room volume",
            fieldUnit: "m³",
            toleranceNote: "45 m³ ± 15%",
            hints: [
                "A clap tells you how long the room takes to forget it.",
                "Clap once, hard, with the phone at arm's length and nothing between you and the walls.",
                "A small room forgets in a fraction of a second. A corridor keeps it."
            ]
        ),
        Level(
            id: 11,
            name: "Resonance Hunt",
            primitive: .spectrum,
            bug: "BUG#0210",
            place: "Holmdel, New Jersey",
            era: "1964",
            task: .peakOrder(count: 3, tolerance: 3),
            minutes: 5.0,
            fieldLabel: "Peak",
            fieldUnit: "Hz",
            toleranceNote: "Three points, ±3 Hz",
            hints: [
                "Three objects in this room will answer. The others will not.",
                "Sweep slowly across the surface. The peak sharpens when you are close.",
                "Write down each number as you find it. The order is not the point this time, the spread is."
            ]
        ),
        Level(
            id: 12,
            name: "The Instrument",
            primitive: .echo,
            bug: "BUG#0217",
            place: "The archive",
            era: "1994",
            task: .suite(length: 3.0, volume: 45, quiet: 6, tolerance: 0.20),
            minutes: 7.0,
            fieldLabel: "Length, volume, quietest",
            fieldUnit: "m, m³, dB",
            toleranceNote: "Each within 20%",
            hints: [
                "Three numbers, one room. The same room you have been measuring for eleven files.",
                "Length first, then volume, then the quietest point. Each one keeps its own reading.",
                "If a number will not settle, the room is not the problem. Change where you stand."
            ]
        )
    ]

    static func level(_ id: Int) -> Level? {
        all.first { $0.id == id }
    }
}
