import AVFoundation
import EduSRS
import InkHanziCore
import SwiftUI

struct StrokePracticeView: View {
    let lesson: InkLesson
    let duePreviews: [FSRSRating: Date]
    let finish: (Int, FSRSRating) throws -> Void
    private let outlines: [CGPath?]

    init(lesson: InkLesson, duePreviews: [FSRSRating: Date], finish: @escaping (Int, FSRSRating) throws -> Void) {
        self.lesson = lesson
        self.duePreviews = duePreviews
        self.finish = finish
        outlines = lesson.strokes.map { $0.outline.flatMap(StrokeOutline.path) }
    }

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var speech = AVSpeechSynthesizer()
    @State private var drawPoints: [InkPoint] = []
    @State private var scores: [Int] = []
    @State private var outcome: StrokeOutcome?
    @State private var previewStart: Date?
    @State private var diagonal = true
    @State private var showGuide = true
    @State private var saved = false
    @State private var saveFailed = false
    @State private var mistakes = 0
    @State private var selectedRating: FSRSRating?

    private var palette: InkPalette { InkPalette(colorScheme: scheme) }
    private var medians: [[InkPoint]] { lesson.strokes.map(\.median) }
    private var finished: Bool { scores.count == medians.count }
    private var score: Int { scores.reduce(0, +) / max(1, scores.count) }
    private var recommendation: FSRSRating { InkPracticeHistory.recommendedRating(score: score, mistakes: mistakes) }
    private var rating: FSRSRating { selectedRating ?? recommendation }
    private var reference: [InkPoint]? { finished ? nil : medians[scores.count] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 26) {
                        worksheet.frame(width: 338)
                        controls.frame(minWidth: 220, idealWidth: 240)
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        worksheet.frame(maxWidth: 420).frame(maxWidth: .infinity)
                        controls
                    }
                }
            }
            .frame(maxWidth: 680)
            .padding(.horizontal, 22)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .tint(palette.cinnabar)
        .task(id: previewStart) {
            guard previewStart != nil else { return }
            try? await Task.sleep(for: .seconds(reduceMotion ? 1.5 : 3.5))
            if !Task.isCancelled { previewStart = nil }
        }
        .onDisappear { speech.stopSpeaking(at: .immediate) }
        .alert("ink.save.failed", isPresented: $saveFailed) {
            Button("ink.ok", role: .cancel) {}
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Label("ink.close", systemImage: "chevron.backward")
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
            }
            Spacer()
            Text("\(lesson.glyph) · \(lesson.pinyin)")
                .font(.system(.title2, design: .serif, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: speak) {
                Label("ink.say", systemImage: "speaker.wave.2")
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
            }
        }
        .buttonStyle(.plain)
    }

    private var worksheet: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if let stroke = reference, !stroke.isEmpty {
                    let name = lesson.strokes[scores.count].name
                    if name == "ink.stroke.number" {
                        Text("ink.stroke.position \(scores.count + 1)").font(.headline)
                    } else {
                        Text(LocalizedStringKey(name)).font(.headline)
                    }
                } else {
                    Label("ink.complete", systemImage: "checkmark")
                        .font(.headline)
                        .foregroundStyle(palette.jade)
                }
                Spacer()
                Text("\(scores.count) / \(medians.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(palette.secondary)
            }

            GeometryReader { geometry in
                TimelineView(.animation(paused: previewStart == nil || reduceMotion)) { clock in
                    let elapsed = previewStart.map { clock.date.timeIntervalSince($0) }
                    let position = elapsed.map { reduceMotion ? Double(medians.count) : max(0, $0 * Double(medians.count) / 3) }
                    InkBoard(
                        palette: palette, diagonal: diagonal,
                        ghost: showGuide ? medians : [],
                        strokes: position == nil ? Array(medians.prefix(scores.count)) : [],
                        outlines: outlines, inProgress: drawPoints,
                        startPoint: position == nil && showGuide ? reference?.first : nil,
                        preview: position.map { (medians, $0) }
                    )
                }
                .contentShape(.rect)
                .highPriorityGesture(DragGesture(minimumDistance: 0).onChanged { gesture in
                    if !finished {
                        previewStart = nil
                        drawPoints.append(normalize(gesture.location, within: geometry.size))
                    }
                }.onEnded { gesture in
                    if let reference {
                        drawPoints.append(normalize(gesture.location, within: geometry.size))
                        let next = StrokeEvaluator().evaluate(drawPoints, against: reference)
                        if next != .ignored { outcome = next }
                        if case .accepted(let tally) = next {
                            scores.append(tally)
                        } else if next != .ignored {
                            mistakes += 1
                        }
                    }
                    drawPoints.removeAll(keepingCapacity: true)
                })
                .accessibilityLabel(Text("ink.grid"))
                .accessibilityValue(Text("\(scores.count) / \(medians.count)"))
            }
            .aspectRatio(1, contentMode: .fit)

            feedback
                .font(.subheadline)
        }
    }

    @ViewBuilder private var feedback: some View {
        if finished {
            Text("ink.score \(score)").foregroundStyle(palette.jade)
        } else if let outcome {
            switch outcome {
            case .wrongDirection:
                Text("ink.retry.direction").foregroundStyle(palette.cinnabar)
            case .wrongStart:
                Text("ink.retry.start").foregroundStyle(palette.cinnabar)
            case .wrongLength:
                Text("ink.retry.length").foregroundStyle(palette.cinnabar)
            case .offTrack:
                Text("ink.retry.track").foregroundStyle(palette.cinnabar)
            case .accepted:
                Text("ink.next.stroke").foregroundStyle(palette.jade)
            case .ignored:
                Text("ink.draw.hint").foregroundStyle(palette.secondary)
            }
        } else {
            Text("ink.draw.hint").foregroundStyle(palette.secondary)
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 14) {
            if finished {
                VStack(alignment: .leading, spacing: 6) {
                    Text(LocalizedStringKey(lesson.meaning)).font(.headline)
                    if !lesson.words.isEmpty {
                        Text(lesson.words.joined(separator: " · ")).foregroundStyle(palette.secondary)
                    }
                }
                Picker("ink.review.rating", selection: Binding(
                    get: { rating },
                    set: { selectedRating = $0 }
                )) {
                    Text("ink.review.again").tag(FSRSRating.again)
                    Text("ink.review.hard").tag(FSRSRating.hard)
                    Text("ink.review.good").tag(FSRSRating.good)
                    Text("ink.review.easy").tag(FSRSRating.easy)
                }
                .pickerStyle(.segmented)
                if let due = duePreviews[rating] {
                    Text("ink.review.next \(due.formatted(date: .abbreviated, time: .shortened))")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                }
                Button("ink.save") {
                    guard !saved else { return }
                    do {
                        try finish(score, rating)
                        saved = true
                        dismiss()
                    } catch {
                        saveFailed = true
                    }
                }
                .buttonStyle(InkPrimaryButtonStyle(palette: palette))
                .disabled(saved)
            } else {
                Button {
                    previewStart = .now
                } label: {
                    Label("ink.replay", systemImage: "play")
                }
                .buttonStyle(InkPrimaryButtonStyle(palette: palette))
            }
            HStack {
                Button {
                    diagonal.toggle()
                } label: {
                    Label(diagonal ? "ink.grid.diagonal" : "ink.grid.square", systemImage: "square.grid.2x2")
                        .frame(minHeight: 44)
                }
                Spacer()
                Button {
                    restart()
                } label: {
                    Label("ink.clear", systemImage: "arrow.counterclockwise")
                        .frame(minHeight: 44)
                }
            }
            .buttonStyle(.plain)
            Toggle("ink.guide", isOn: $showGuide)
        }
    }

    private func normalize(_ point: CGPoint, within size: CGSize) -> InkPoint {
        InkPoint(point.x / max(size.width, 1), point.y / max(size.height, 1))
    }

    private func restart() {
        scores.removeAll(keepingCapacity: true)
        mistakes = 0
        selectedRating = nil
        previewStart = nil
        outcome = nil
    }

    private func speak() {
        speech.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: lesson.glyph)
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        speech.speak(utterance)
    }
}
