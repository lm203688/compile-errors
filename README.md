# Compile Errors: Field Notes

A phone is an instrument. Volume I turns the speaker, the microphone and the clock into four measurement primitives, and then asks the player to measure the room they are standing in.

Twelve files. Each one is a real measurement with a real tolerance. Nothing is faked and nothing is simulated.

## Build

Requires Xcode 16 and [xcodegen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
open CompileErrors.xcodeproj
```

Minimum iOS 17. iPhone and iPad, portrait. No dependencies, no packages, no services.

`gh workflow run build.yml` (or any push to `main`) produces an unsigned simulator build in the workflow artifacts. The `iphoneos` job proves the app compiles for a real device; installing it needs a signing identity, which is deliberately not in this repository.

## The four primitives

All of Volume I is built out of these. Everything else in the app is presentation.

**Time of flight.** A 12 ms sweep from 17.5 to 19.5 kHz leaves the speaker, bounces, and comes back. The time origin is the *direct* arrival at the microphone, not the moment playback started, so the output and input latency of the device cancel without any calibration. Distance = Δt × 343 / 2. Guard band 2.5 ms, so the nearest measurable surface is about 43 cm. If the ultrasonic sweep returns nothing, the same maths runs on an audible 3.5 kHz burst, silently.

**Resonance.** A 0.55 s log sweep from 180 Hz to 1.2 kHz. Flat in energy per octave, so a cavity shows up as a bump rather than as the sweep itself. Peak found in the magnitude spectrum with a parabolic fit, so the answer is not quantised to the FFT bin width.

**Sound level.** RMS over 200 ms, converted to dBFS and offset by a calibration constant. Only differences between two places are ever judged, so the offset does not need to be right.

**Decay.** A clap, then the envelope in 10 ms blocks. RT60 from the −5 dB to −25 dB slope. Volume by Sabine with one calibrated constant standing in for a normally furnished room: V ≈ RT60 × 55.

The FFT is hand written radix-2. Forty lines of arithmetic was not worth a framework dependency.

## The twelve files

| # | Name | Primitive | Solved when |
|---|---|---|---|
| 1 | First Echo | time of flight | an echo is seen |
| 2 | One Meter | time of flight | 1.00 m ± 0.15, median of three |
| 3 | The Long Wall | time of flight | 3.00 m ± 0.20 |
| 4 | Two Walls | time of flight | two faces 0.50 m apart ± 0.15 |
| 5 | Bottle Note | resonance | three peaks, ascending, 5 Hz apart |
| 6 | Tuning | resonance | filled / empty ratio 1.40 ± 0.15 |
| 7 | Doppler | resonance | blade rate 120 Hz ± 5% |
| 8 | Speed Trap | time of flight | 0.60 m/s ± 10% |
| 9 | Silence Map | sound level | 6 dB below the reference |
| 10 | Clap Room | decay | 45 m³ ± 15% |
| 11 | Resonance Hunt | resonance | three points, 3 Hz apart |
| 12 | The Instrument | all four | length, volume and quietest point, each within 20% |

Third file is the divider. The room you are in is almost certainly shorter than three metres, so the player has to walk out into a corridor. That step is the whole product: it is the moment the game stops being a sound-effect toy.

## What is verified and what is not

Verified here: the project generates, both build targets compile, the app runs, the DSP is exercised by the numbers above.

Not verified, because it needs a device in a room: the 15 cm accuracy claim, and the real-world rate at which the ultrasonic path degrades on older hardware. The fallback exists precisely because that rate is unknown. Measure first with `docs/bench.md` before trusting a tolerance.

## Text

All narrative is in `Sources/Core/Narrative.swift`, English only. Based on *The World's Compile Errors* by Li Xing, used with the author's permission. The game never links out and never sells anything; the book links to the game, not the other way round.

## Screenshots

`docs/*.png` are captured by CI on an iPhone 16 Pro Max simulator, not mocked up: `Shots` workflow boots the simulator, launches the app with `--screen=` and takes the picture. Four screens: prologue, archive list, a measurement in progress, a closed file.
