import SwiftUI

// MARK: - Measure

struct MeasureView: View {
    let level: Level

    @StateObject private var measurer: Measurer
    @EnvironmentObject private var progress: Progress
    @Environment(\.dismiss) private var dismiss

    @State private var hintLevel = 0
    @State private var showArchive = false
    @State private var lastClosed: Double?

    init(level: Level) {
        self.level = level
        _measurer = StateObject(wrappedValue: Measurer(level: level))
    }

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                epigraph
                Rule()
                Spacer(minLength: 8)
                display
                statusBlock
                    .padding(.top, 4)
                Spacer(minLength: 12)
                controls
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: 640)
        }
        .navigationTitle(level.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Ink.ground, for: .navigationBar)
        .onAppear {
            Task { await measurer.begin() }
            if measurer.isDemo { Task { await runDemo() } }
        }
        .onDisappear { measurer.pause() }
        .onChange(of: measurer.solved) { _, solved in
            guard solved else { return }
            let value = measurer.readings.last ?? 0
            lastClosed = value
            progress.close(level, value: value)
            showArchive = true
        }
        .fullScreenCover(isPresented: $showArchive) {
            ArchiveView(level: level, reading: lastClosed ?? measurer.readings.last ?? 0) {
                showArchive = false
                dismiss()
            }
        }
    }

    private func runDemo() async {
        for pause in [2_200_000_000, 2_800_000_000, 2_800_000_000] {
            try? await Task.sleep(nanoseconds: UInt64(pause))
            guard !measurer.solved else { return }
            measurer.actDemo()
        }
    }

    // MARK: Parts

    private var epigraph: some View {
        Text(Narrative.epigraph[level.id] ?? "")
            .font(Face.serif(16))
            .italic()
            .lineSpacing(4)
            .foregroundStyle(Ink.dim)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 18)
    }

    private var display: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Caption(text: level.fieldLabel)
                Spacer()
                Text(level.bug)
                    .font(Face.label(10))
                    .foregroundStyle(Ink.dim.opacity(0.7))
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(measurer.fieldValue)
                    .font(Face.mono(measurer.readings.isEmpty ? 30 : 56, weight: .light))
                    .foregroundStyle(measurer.solved ? Ink.signal : .white)
                    .contentTransition(.numericText())
                    .animation(.easeOut(duration: 0.25), value: measurer.fieldValue)
                Text(unitLabel)
                    .font(Face.mono(15))
                    .foregroundStyle(Ink.dim)
            }

            Text(measurer.detail.isEmpty ? level.toleranceNote : measurer.detail)
                .font(Face.label(11))
                .foregroundStyle(Ink.dim)

            if measurer.liveOn {
                LiveBar(level: measurer.live)
                    .padding(.top, 4)
            }

            readingDots
                .padding(.top, 6)
        }
        .padding(.vertical, 22)
    }

    private var unitLabel: String {
        switch level.task {
        case .detectEcho: return ""
        case .silence, .suite: return "dB"
        default: return level.fieldUnit
        }
    }

    private var readingDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<dotCount, id: \.self) { index in
                Rectangle()
                    .fill(index < measurer.readings.count ? Ink.accent : Ink.rule)
                    .frame(width: 18, height: 2)
            }
            Spacer()
            Text("\(measurer.minutesFormatted) min")
                .font(Face.label(10))
                .foregroundStyle(Ink.dim.opacity(0.6))
        }
    }

    private var dotCount: Int {
        switch level.task {
        case .distance: return 3
        case .peakOrder(let count, _): return count
        case .ratio: return 2
        case .roomVolume: return 2
        case .suite: return 3
        default: return 1
        }
    }

    private var statusBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(measurer.status)
                .font(Face.serif(15))
                .lineSpacing(5)
                .foregroundStyle(Ink.body)
                .fixedSize(horizontal: false, vertical: true)

            if hintLevel > 1 {
                Text(level.hints[min(hintLevel, level.hints.count - 1)])
                    .font(Face.serif(14))
                    .lineSpacing(5)
                    .foregroundStyle(Ink.accent.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if hintLevel < level.hints.count - 1 {
                Button {
                    withAnimation { hintLevel += 1 }
                } label: {
                    Text("Hint")
                        .font(Face.label(12))
                        .foregroundStyle(Ink.dim)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var controls: some View {
        VStack(spacing: 10) {
            InstrumentButton(title: measurer.actionTitle, enabled: !measurer.busy && !measurer.solved) {
                Task { await measurer.act() }
            }
            if measurer.readings.isEmpty == false && !measurer.solved {
                QuietButton(title: "Start this file again") { measurer.reset() }
            }
        }
    }
}

// MARK: - Live bar

struct LiveBar: View {
    let level: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Rectangle().fill(Ink.rule)
                Rectangle()
                    .fill(Ink.signal.opacity(0.8))
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 3)
    }

    private var fraction: Double {
        let normalized = (level - 20) / 80
        return min(1, max(0.02, normalized))
    }
}

// MARK: - Archive

struct ArchiveView: View {
    let level: Level
    let reading: Double
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    Rule()

                    Text(Narrative.dossier[level.id] ?? "")
                        .font(Face.serif(16))
                        .lineSpacing(7)
                        .foregroundStyle(Ink.body)

                    Rule()

                    VStack(alignment: .leading, spacing: 8) {
                        Caption(text: level.fieldLabel)
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(formatted)
                                .font(Face.mono(30, weight: .light))
                                .foregroundStyle(Ink.accent)
                            Text(level.fieldUnit)
                                .font(Face.mono(13))
                                .foregroundStyle(Ink.dim)
                        }
                        Text(level.toleranceNote)
                            .font(Face.label(10))
                            .foregroundStyle(Ink.dim)
                    }

                    Text(Narrative.mark)
                        .font(Face.mono(15))
                        .foregroundStyle(Ink.dim)
                        .padding(.top, 10)

                    InstrumentButton(title: "Back to the archive") { onClose() }
                        .padding(.top, 18)
                }
                .padding(26)
                .frame(maxWidth: 640, alignment: .leading)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Caption(text: "File \(level.fileNumber) · closed")
            Text(level.bug)
                .font(Face.mono(22, weight: .medium))
                .foregroundStyle(.white)
            Text("\(level.place) · \(level.era)")
                .font(Face.mono(12))
                .foregroundStyle(Ink.dim)
        }
    }

    private var formatted: String {
        switch level.task {
        case .detectEcho: return "yes"
        case .silence, .suite: return String(format: "%+.1f", reading)
        case .roomVolume: return String(format: "%.0f", reading)
        default: return String(format: "%.2f", reading)
        }
    }
}
