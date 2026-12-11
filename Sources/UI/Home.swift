import Foundation
import SwiftUI

// MARK: - Entry

@main
struct FieldNotesApp: App {
    @StateObject private var progress = Progress()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(progress)
                .preferredColorScheme(.dark)
                .tint(Ink.accent)
        }
    }
}

// MARK: - Root

struct RootView: View {
    @EnvironmentObject private var progress: Progress

    /// Screenshot hook for CI. `--screen=home|level|archive|prologue` renders a
    /// fixed screen without touching saved progress.
    private var route: String? {
        ProcessInfo.processInfo.arguments
            .first { $0.hasPrefix("--screen=") }?
            .replacingOccurrences(of: "--screen=", with: "")
    }

    private var demoFlow: Bool {
        ProcessInfo.processInfo.arguments.contains("--demo-flow") || Measurer.demoRequested
    }

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()
            if demoFlow {
                DemoFlowView()
            } else if let route {
                PreviewRoute(name: route)
            } else if progress.prologueSeen {
                HomeView()
                    .transition(.opacity)
            } else {
                PrologueView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.6), value: progress.prologueSeen)
    }
}

// MARK: - Demo flow

/// Walks the review recording: prologue, then a file, then the archive entry.
/// Only reachable with `--demo-flow`; normal launches never enter it.
struct DemoFlowView: View {
    @EnvironmentObject private var progress: Progress
    @State private var stage = 0

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()
            switch stage {
            case 0:
                PrologueView()
            default:
                NavigationStack {
                    MeasureView(level: Levels.all[1])
                        .environmentObject(progress)
                }
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 13_000_000_000)
            withAnimation(.easeInOut(duration: 0.6)) { stage = 1 }
        }
    }
}

// MARK: - Prologue

struct PreviewRoute: View {
    let name: String

    var body: some View {
        switch name {
        case "home":
            HomeView()
        case "level":
            NavigationStack { MeasureView(level: Levels.all[1]) }
        case "archive":
            ArchiveView(level: Levels.all[2], reading: 1.02) {}
        default:
            PrologueView()
        }
    }
}

struct PrologueView: View {
    @EnvironmentObject private var progress: Progress
    @State private var shown = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 40)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(0..<min(shown, Narrative.prologue.count), id: \.self) { index in
                        Text(Narrative.prologue[index])
                            .font(Face.serif(19))
                            .lineSpacing(7)
                            .foregroundStyle(Ink.body)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, 28)
                .frame(maxWidth: 620, alignment: .leading)
            }

            Spacer(minLength: 20)

            VStack(spacing: 14) {
                if shown < Narrative.prologue.count {
                    QuietButton(title: "Continue") { advance() }
                } else {
                    InstrumentButton(title: "Begin") {
                        progress.markPrologueSeen()
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 30)
        }
        .onAppear {
            advance()
            if Measurer.demoRequested || ProcessInfo.processInfo.arguments.contains("--demo-flow") {
                Task {
                    for _ in 0..<9 {
                        try? await Task.sleep(nanoseconds: 1_700_000_000)
                        advance()
                    }
                }
            }
        }
    }

    private func advance() {
        guard shown < Narrative.prologue.count else { return }
        withAnimation(.easeOut(duration: 0.5)) {
            shown += 1
        }
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject private var progress: Progress
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ZStack {
                Ink.ground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        header
                        Rule()
                        resumeCard
                        fileList
                        footer
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    .padding(.bottom, 40)
                    .frame(maxWidth: 640, alignment: .leading)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(Ink.dim)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Caption(text: "Compile Errors")
            Text("Field Notes")
                .font(Face.serif(34))
                .foregroundStyle(.white)
            Text("Volume I · Sound")
                .font(Face.label(12))
                .foregroundStyle(Ink.accent)
            Text("\(progress.closedCount) of \(progress.total) files closed")
                .font(Face.mono(12))
                .foregroundStyle(Ink.dim)
        }
    }

    private var resumeCard: some View {
        let level = progress.nextOpen
        return NavigationLink {
            MeasureView(level: level)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                Caption(text: progress.finished ? "All files closed" : "Next file")
                Text("\(level.fileNumber) · \(level.name)")
                    .font(Face.mono(20, weight: .medium))
                    .foregroundStyle(.white)
                Text("\(level.bug) · \(level.place), \(level.era)")
                    .font(Face.mono(12))
                    .foregroundStyle(Ink.dim)
                if !progress.finished {
                    HStack(spacing: 6) {
                        Text(level.primitive.title)
                            .font(Face.label(11))
                            .foregroundStyle(Ink.accent)
                        Text("·")
                            .foregroundStyle(Ink.dim)
                        Text(level.toleranceNote)
                            .font(Face.label(11))
                            .foregroundStyle(Ink.dim)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Ink.panel)
            .overlay(Rectangle().stroke(Ink.rule, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var fileList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Caption(text: "The archive")
                .padding(.bottom, 12)

            ForEach(Levels.all) { level in
                NavigationLink {
                    MeasureView(level: level)
                } label: {
                    FileRow(level: level,
                            closed: progress.isClosed(level.id),
                            unlocked: progress.isUnlocked(level.id))
                }
                .buttonStyle(.plain)
                .disabled(!progress.isUnlocked(level.id))
                Rule()
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Narrative.mark)
                .font(Face.mono(13))
                .foregroundStyle(Ink.dim)
            Text("Based on The World's Compile Errors by Li Xing.")
                .font(Face.label(10))
                .foregroundStyle(Ink.dim.opacity(0.7))
        }
    }
}

struct FileRow: View {
    let level: Level
    let closed: Bool
    let unlocked: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(level.fileNumber)
                .font(Face.mono(13))
                .foregroundStyle(closed ? Ink.signal : Ink.dim)
                .frame(width: 26, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                Text(level.name)
                    .font(Face.mono(15, weight: .regular))
                    .foregroundStyle(unlocked ? .white : Ink.dim.opacity(0.5))
                Text("\(level.bug) · \(level.place)")
                    .font(Face.label(10))
                    .foregroundStyle(Ink.dim.opacity(unlocked ? 0.8 : 0.4))
            }

            Spacer(minLength: 8)

            if closed {
                Text("closed")
                    .font(Face.label(10))
                    .foregroundStyle(Ink.signal)
            } else if !unlocked {
                Image(systemName: "lock")
                    .font(.system(size: 11))
                    .foregroundStyle(Ink.dim.opacity(0.4))
            }
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject private var progress: Progress
    @Environment(\.dismiss) private var dismiss
    @State private var confirmErase = false

    var body: some View {
        NavigationStack {
            ZStack {
                Ink.ground.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
                        section(title: "The instrument", lines: [
                            "Volume I measures with the speaker, the microphone and the clock. Six sensors, four primitives, twelve files.",
                            "Above 17 kHz the sweep is inaudible to most adults. If a device cannot hear it, the instrument drops to an audible click without saying so."
                        ])

                        section(title: "Privacy", lines: [
                            "Audio is processed on this phone and discarded. Nothing is stored, nothing is uploaded, and there is no account.",
                            "The only thing saved is which files you have closed and the number you closed them with."
                        ])

                        VStack(alignment: .leading, spacing: 12) {
                            Caption(text: "Progress")
                            QuietButton(title: "Erase all files") { confirmErase = true }
                        }

                        section(title: "Source", lines: [
                            "Based on The World's Compile Errors by Li Xing. Used with permission of the author.",
                            "Field Notes · Volume I · build 1"
                        ])

                        Spacer(minLength: 20)
                    }
                    .padding(24)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Ink.accent)
                }
            }
            .confirmationDialog("Erase every closed file?", isPresented: $confirmErase) {
                Button("Erase", role: .destructive) { progress.erase() }
            }
        }
    }

    private func section(title: String, lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Caption(text: title)
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(Face.serif(15))
                    .lineSpacing(5)
                    .foregroundStyle(Ink.body)
            }
        }
    }
}
