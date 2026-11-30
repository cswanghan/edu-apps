import PhonixCore
import SwiftUI

struct PhonixLessonView: View {
    let lesson: PhonemeLesson
    let accent: PhonixAccent
    let didComplete: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var audio = PhonixAudio()
    @State private var step = 0
    @State private var slow = false
    @State private var glideProgress = 0.0
    @State private var heardPrompt = false
    @State private var quiz: WordListeningQuiz

    init(lesson: PhonemeLesson, accent: PhonixAccent, didComplete: @escaping () -> Void) {
        self.lesson = lesson
        self.accent = accent
        self.didComplete = didComplete
        _quiz = State(initialValue: WordListeningQuiz(pairs: lesson.pairs(in: accent)))
    }

    private static let titles: [LocalizedStringKey] = [
        "phonix.hear", "phonix.diagram", "phonix.pairs", "phonix.record",
        "phonix.spelling", "phonix.quiz"
    ]

    private var palette: PhonixPalette { PhonixPalette(scheme: scheme) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                Text(Self.titles[step])
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                content
                if step < Self.titles.count - 1 {
                    Button(step == 3 && !audio.hasTake ? "phonix.skip" : "phonix.next") {
                        audio.stop()
                        step += 1
                    }
                    .buttonStyle(PhonixPrimaryButton(palette: palette))
                    if step > 0 {
                        Button("phonix.back") {
                            audio.stop()
                            step -= 1
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .tint(palette.indigo)
        .onDisappear { audio.discard() }
        .onChange(of: scenePhase) { _, next in
            if next == .background { audio.stop() }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack {
                Button { dismiss() } label: {
                    Label("phonix.close", systemImage: "xmark")
                        .labelStyle(.iconOnly)
                        .frame(width: 44, height: 44)
                }
                Spacer()
                Text("/\(lesson.symbol(in: accent))/ · \(accent.rawValue)")
                    .font(.system(.headline, design: .rounded))
                Spacer()
                Text("\(step + 1) / \(Self.titles.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(palette.secondary)
            }
            .buttonStyle(.plain)
            ProgressView(value: Double(step + 1), total: Double(Self.titles.count))
                .accessibilityLabel(Text("phonix.lesson.progress"))
        }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case 0:
            VStack(alignment: .leading, spacing: 12) {
                Text("/\(lesson.symbol(in: accent))/")
                    .font(.system(size: 64, weight: .semibold, design: .rounded))
                Text("phonix.synthetic")
                    .font(.subheadline)
                    .foregroundStyle(palette.secondary)
                wordButton(lesson.words[0], spelling: false)
                Toggle("phonix.slow", isOn: $slow)
                recordedExamples
            }
        case 1:
            VStack(alignment: .leading, spacing: 12) {
                PhonixDiagram(lesson: lesson, palette: palette, progress: glideProgress)
                    .frame(maxWidth: 420)
                    .padding(14)
                    .background(palette.surface, in: .rect(cornerRadius: 10))
                Text(locale.language.languageCode?.identifier == "zh" ? lesson.chineseGuide : lesson.englishGuide)
                    .fixedSize(horizontal: false, vertical: true)
                Label(lesson.voiced ? "phonix.voiced" : "phonix.unvoiced", systemImage: lesson.voiced ? "waveform" : "wind")
                    .foregroundStyle(palette.indigo)
                if lesson.endPose != nil {
                    Button("phonix.glide", systemImage: "arrow.left.and.right") {
                        audio.speak(lesson.words[0].text, accent: accent, slow: slow)
                        withAnimation(reduceMotion ? nil : .linear(duration: 0.65)) {
                            glideProgress = glideProgress == 0 ? 1 : 0
                        }
                    }
                    .frame(minHeight: 44)
                }
            }
        case 2:
            VStack(alignment: .leading, spacing: 8) {
                Text("phonix.synthetic").foregroundStyle(palette.secondary).font(.subheadline)
                if lesson.pairs(in: accent).isEmpty {
                    Text("phonix.pairs.unavailable").foregroundStyle(palette.secondary)
                    ForEach(lesson.words, id: \.self) { wordButton($0, spelling: false) }
                }
                ForEach(lesson.pairs(in: accent), id: \.self) { row in
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) {
                            ForEach(row, id: \.self) { wordButton($0, spelling: false) }
                        }
                        VStack(spacing: 8) {
                            ForEach(row, id: \.self) { wordButton($0, spelling: false) }
                        }
                    }
                }
            }
        case 3:
            recording
        case 4:
            VStack(spacing: 8) {
                ForEach(lesson.words, id: \.self) { wordButton($0, spelling: true) }
            }
        default:
            quizContent
        }
    }

    @ViewBuilder private var recordedExamples: some View {
        let examples = PhonixRecordedExample.catalog.filter { $0.lesson == lesson.id && $0.accent == accent }
        ForEach(examples) { example in
            if let url = example.url {
                VStack(alignment: .leading, spacing: 6) {
                    Text(accent == .american ? "phonix.recorded.ga" : "phonix.recorded.nearRP")
                        .font(.subheadline)
                        .foregroundStyle(palette.secondary)
                    Button {
                        audio.playRecordedReference(url, slow: slow)
                    } label: {
                        Label {
                            if example.isSentence {
                                Text("phonix.recorded.inSentence \(example.label)")
                            } else {
                                Text(example.label)
                            }
                        } icon: {
                            Image(systemName: "speaker.wave.2")
                        }
                        .font(.headline)
                        .frame(minHeight: 44, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                    if audio.status == .failed {
                        Text("phonix.recorded.failure").font(.footnote).foregroundStyle(palette.coralInk)
                    }
                }
            }
        }
    }

    private var recording: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("phonix.record.hint").foregroundStyle(palette.secondary)
            wordButton(lesson.words[0], spelling: false)
                .disabled(audio.status == .recording || audio.status == .pending)
            waveform("phonix.reference.audio", samples: audio.referenceLevels, color: palette.indigo)
            waveform("phonix.audio.take", samples: audio.levels, color: palette.coral)
            Button {
                Task { await audio.toggleRecording() }
            } label: {
                Label(
                    audio.status == .recording ? "phonix.stop" : "phonix.record.start",
                    systemImage: audio.status == .recording ? "stop.fill" : "mic"
                )
                .foregroundStyle(palette.coralInk)
                .frame(minHeight: 44)
            }
            .disabled(audio.status == .pending)
            if audio.hasTake && audio.status != .recording {
                Button {
                    audio.playComparison(lesson.words[0].text, accent: accent, slow: slow)
                } label: {
                    Label("phonix.compare.audio", systemImage: "ear")
                        .frame(minHeight: 44)
                }
                Button { audio.playTake() } label: {
                    Label("phonix.take", systemImage: "play")
                        .frame(minHeight: 44)
                }
            }
            if audio.status == .denied {
                Text("phonix.record.denied")
                Button("phonix.settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .frame(minHeight: 44)
            } else if audio.status == .failed {
                Text("phonix.record.failed").foregroundStyle(palette.coralInk)
            }
        }
        .task { audio.prepareReference(lesson.words[0].text, accent: accent, slow: slow) }
    }

    private func waveform(_ name: LocalizedStringKey, samples: [Double], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(.caption).foregroundStyle(palette.secondary)
            Canvas { context, size in
                let spacing = size.width / 48
                let width = max(1, spacing * 0.63)
                for (index, value) in samples.prefix(48).enumerated() {
                    let height = max(2, size.height * min(1, value))
                    let bounds = CGRect(x: spacing * Double(index), y: (size.height - height) / 2, width: width, height: height)
                    context.fill(Path(roundedRect: bounds, cornerRadius: width / 2), with: .color(color))
                }
            }
            .frame(height: 42)
            .accessibilityHidden(true)
        }
        .padding(8)
        .background(palette.surface, in: .rect(cornerRadius: 8))
    }

    @ViewBuilder private var quizContent: some View {
        if let round = quiz.current {
            VStack(alignment: .leading, spacing: 12) {
                Text("phonix.question \(quiz.index + 1) / \(quiz.rounds.count)")
                    .foregroundStyle(palette.secondary)
                    .font(.subheadline.monospacedDigit())
                Button {
                    audio.speak(round.target.text, accent: accent)
                    heardPrompt = true
                } label: {
                    Label("phonix.play.prompt", systemImage: "speaker.wave.2")
                        .frame(minHeight: 44)
                }
                ForEach(round.options, id: \.self) { word in
                    Button { quiz.select(word) } label: {
                        Text(word.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!heardPrompt || quiz.selection != nil)
                }
                if let selection = quiz.selection {
                    if selection == round.target {
                        Label("phonix.correct", systemImage: "checkmark").foregroundStyle(palette.jade)
                    } else {
                        Text("phonix.answer \(round.target.text)").foregroundStyle(palette.coralInk)
                    }
                    Button("phonix.next") {
                        audio.stop()
                        quiz.advance()
                        heardPrompt = false
                    }
                    .buttonStyle(PhonixPrimaryButton(palette: palette))
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if quiz.rounds.isEmpty {
                    Text("phonix.quiz.unavailable").foregroundStyle(palette.secondary)
                } else {
                    Text("phonix.result \(quiz.score) / \(quiz.rounds.count)")
                        .font(.title2.bold().monospacedDigit())
                }
                Button("phonix.finish") {
                    didComplete()
                    dismiss()
                }
                .buttonStyle(PhonixPrimaryButton(palette: palette))
            }
        }
    }

    private func wordButton(_ word: PhonixWord, spelling: Bool) -> some View {
        Button {
            audio.speak(word.text, accent: accent, slow: slow)
        } label: {
            HStack(spacing: 10) {
                let middle = Text(word.spelling).foregroundStyle(palette.coralInk)
                Group {
                    if spelling {
                        Text("\(Text(word.prefix))\(middle)\(Text(word.suffix))")
                    } else {
                        Text(word.text)
                    }
                }
                .font(.title2.weight(.semibold))
                Spacer()
                Image(systemName: "speaker.wave.2")
                    .font(.body)
                    .foregroundStyle(palette.indigo)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .frame(minHeight: 48)
            .background(palette.surface, in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("phonix.play.word \(word.text)"))
    }
}
