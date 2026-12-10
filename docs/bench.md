# Bench protocol

Run this before trusting any tolerance in the app. It takes fifteen minutes and one phone, and it is the only thing standing between "it compiles" and "it measures".

## What you need

A hard flat wall, a tape measure, a corridor at least four metres long, a doorway, and a room with soft furniture.

## Echo accuracy

For each of 0.5, 1.0, 2.0 and 3.0 m: stand at the tape mark, hold the phone at chest height facing the wall square on, and press Pulse five times.

Record the five readings. A pass is: mean error ≤ 15 cm, spread (max − min) ≤ 10 cm, at 3.0 m the error may reach 25 cm.

Repeat with the phone held at 45° to the wall. If accuracy collapses, the guard band is too short and `guardTime` in `EchoRanger.analyse` needs raising.

## Ultrasonic degradation

Put the phone under a thick blanket, or hold it against fabric so the high band is absorbed, and pulse at 1.0 m. If readings stop appearing, the fallback is doing the work. Count how often the fallback fires on the oldest device you have.

## Resonance

Take a glass, a mug and a bottle. Sweep each with the phone held 2 cm above the opening. Note the three peaks. They should differ by at least 50 Hz and repeat within 5 Hz across three sweeps.

## Decay

Clap once in: a small bedroom, a corridor, a stairwell. Expected RT60 roughly 0.35 s, 0.8 s, 1.6 s. If a corridor reads the same as a bedroom, the −5/−25 dB window is picking up noise and should move to −5/−20.

## Silence

Stand in the middle of a room, press Start here, then walk to a corner. The app needs a 6 dB drop. Typical furnished rooms give 3–8 dB corner to centre. If corners do not drop 6 dB, the level is being dominated by the phone's own gain control and `AVAudioSession` needs `.measurement` verified on that device.

## Record the result

Write the four numbers into the archive page of the device you tested, and note the model. Tolerances in the level table are calibrated to iPhone 16; older devices are allowed 50% wider.
