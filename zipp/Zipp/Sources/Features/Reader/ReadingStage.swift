import SwiftUI
import ZippCore

struct ReadingStage: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Binding var theme: ReadingTheme
    @State private var index = 0
    @State private var speed = 300
    @State private var playing = false
    @State private var showQuiz = false
    @State private var showPassage = false
    @State private var displayedFrames = Set<Int>()
    @State private var displaySeconds = 0.0
    @State private var result: ReadingJournalEntry?

    let passage: ReadingPassage
    let tokens: [ReadingToken]
    let speedRange: ClosedRange<Int>
    let saveResult: (ReadingJournalEntry) -> Void

    init(
        passage: ReadingPassage,
        theme: Binding<ReadingTheme>,
        pro: Bool = false,
        saveResult: @escaping (ReadingJournalEntry) -> Void
    ) {
        self.passage = passage
        self.saveResult = saveResult
        self.tokens = ReadingEngine.tokenize(passage.text)
        self._theme = theme
        speedRange = pro ? ReadingEngine.proSpeedRange : ReadingEngine.speedRange
    }

    var body: some View {
        VStack(spacing: 12) {
            header
            Spacer(minLength: 0)
            if tokens.indices.contains(index) {
                Button {
                    playing.toggle()
                } label: {
                    FocusWord(token: tokens[index], theme: theme)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(playing ? "zipp.pause" : "zipp.play")
                .accessibilityValue(tokens[index].text)
            }
            Spacer(minLength: 0)
            speedControl
            ProgressView(value: Double(index + 1), total: Double(max(1, tokens.count)))
                .tint(ReadingTheme.crimson)
                .accessibilityLabel("zipp.progress")
            if let result, passage.questions.isEmpty {
                ReadingResultValues(entry: result, percentage: nil)
                    .foregroundStyle(theme.secondary)
            }
            controls
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 12)
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.canvas.ignoresSafeArea())
        .foregroundStyle(theme.ink)
        .preferredColorScheme(theme == .dark ? .dark : .light)
        .statusBarHidden(playing)
        .task(id: playing) {
            guard playing else { return }
            var warmup = 0
            while !Task.isCancelled, playing, tokens.indices.contains(index) {
                let delay = ReadingEngine.duration(for: tokens[index], speed: speed, warmupStep: warmup, speedRange: speedRange)
                let frame = index
                let start = ContinuousClock.now
                do {
                    try await Task.sleep(for: .seconds(delay))
                } catch {
                    return
                }
                guard !Task.isCancelled, playing, frame == index else { return }
                let elapsed = start.duration(to: .now).components
                let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
                displaySeconds += max(0, seconds)
                displayedFrames.insert(frame)
                if index + 1 == tokens.count {
                    playing = false
                    if passage.questions.isEmpty {
                        _ = record(comprehension: nil)
                    } else {
                        showQuiz = true
                    }
                    return
                }
                index += 1
                warmup += 1
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playing = false }
        }
        .sheet(isPresented: $showQuiz) {
            ReadingQuiz(passage: passage, theme: theme, speed: speed, speedRange: speedRange) { score in
                record(comprehension: score)
            }
        }
        .sheet(isPresented: $showPassage) {
            NavigationStack {
                ScrollView {
                    Text(passage.text)
                        .font(.title3)
                        .lineSpacing(8)
                        .frame(maxWidth: 610, alignment: .leading)
                        .padding(24)
                        .frame(maxWidth: .infinity)
                }
                .navigationTitle(passage.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("zipp.done") { showPassage = false } }
            }
        }
    }

    private func record(comprehension: Double?) -> ReadingJournalEntry? {
        if let result { return result }
        guard displayedFrames.count == tokens.count,
              let entry = ReadingJournalEntry(
                passage: passage,
                words: ReadingJournalEntry.countWords(passage.text),
                seconds: displaySeconds,
                comprehension: comprehension
              ) else { return nil }
        result = entry
        saveResult(entry)
        return entry
    }

    private var header: some View {
        HStack {
            Button("zipp.close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
            Text(passage.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
                .frame(maxWidth: .infinity)
            Button("zipp.fullText", systemImage: "doc.plaintext") {
                playing = false
                showPassage = true
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: 44, minHeight: 44)
        }
        .opacity(playing ? 0 : 1)
        .allowsHitTesting(!playing)
        .accessibilityHidden(playing)
        .buttonStyle(.plain)
    }

    private var speedControl: some View {
        HStack(spacing: 16) {
            Button("zipp.slower", systemImage: "minus") { speed -= 25 }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .disabled(speed <= speedRange.lowerBound)
            Text("\(speed) WPM")
                .font(.system(.footnote, design: .monospaced))
                .accessibilityLabel("zipp.speed")
                .accessibilityValue("\(speed) WPM")
            Button("zipp.faster", systemImage: "plus") { speed += 25 }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .disabled(speed >= speedRange.upperBound)
        }
        .buttonStyle(.bordered)
        .tint(theme.ink)
        .opacity(playing ? 0 : 1)
        .allowsHitTesting(!playing)
        .accessibilityHidden(playing)
    }

    private var controls: some View {
        HStack {
            Button("zipp.rewind", systemImage: "backward.end") {
                playing = false
                index = ReadingEngine.rewindIndex(in: tokens, from: index)
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: 44, minHeight: 44)
            .disabled(index == 0)
            Spacer()
            Button(playing ? "zipp.pause" : "zipp.play", systemImage: playing ? "pause.fill" : "play.fill") {
                playing.toggle()
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: 52, minHeight: 44)
            .disabled(tokens.isEmpty)
            Spacer()
            if index + 1 == tokens.count, !playing, !passage.questions.isEmpty {
                Button("zipp.quiz", systemImage: "text.badge.checkmark") { showQuiz = true }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: 44, minHeight: 44)
            } else {
                Button("zipp.next", systemImage: "forward.end") {
                    playing = false
                    index += 1
                }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .disabled(index + 1 >= tokens.count)
            }
        }
        .buttonStyle(.bordered)
        .tint(theme.ink)
    }
}

private struct FocusWord: View {
    @ScaledMetric(relativeTo: .largeTitle) private var pointSize = 44.0
    @Environment(\.displayScale) private var displayScale

    let token: ReadingToken
    let theme: ReadingTheme

    var body: some View {
        Canvas { context, size in
            let pivotX = (size.width * 0.38 * displayScale).rounded() / displayScale
            let middle = size.height / 2
            let bounds = CGSize(width: 10_000, height: 10_000)
            let split = token.segments
            let colors = (theme.ink, ReadingTheme.crimson)

            func resolve(_ string: String, color: Color, size: Double) -> GraphicsContext.ResolvedText {
                context.resolve(Text(verbatim: string).font(.system(size: size, weight: .medium)).foregroundColor(color))
            }

            let desiredPrefix = resolve(split.prefix, color: colors.0, size: pointSize).measure(in: bounds).width
            let desiredFocus = resolve(split.focus, color: colors.1, size: pointSize).measure(in: bounds).width
            let desiredSuffix = resolve(split.suffix, color: colors.0, size: pointSize).measure(in: bounds).width
            let leftScale = pivotX / max(1, desiredPrefix + desiredFocus / 2)
            let rightScale = (size.width - pivotX) / max(1, desiredSuffix + desiredFocus / 2)
            let fittedSize = pointSize * min(1, leftScale, rightScale)

            let prefix = resolve(split.prefix, color: colors.0, size: fittedSize)
            let focus = resolve(split.focus, color: colors.1, size: fittedSize)
            let suffix = resolve(split.suffix, color: colors.0, size: fittedSize)
            let halfFocus = focus.measure(in: bounds).width / 2

            let lane = max(36, fittedSize * 0.75)
            for y in [middle - lane, middle + lane] {
                let rule = CGRect(x: 0, y: y, width: size.width, height: 1 / displayScale)
                context.fill(Path(rule), with: .color(theme.rule))
                let dash = CGRect(x: pivotX - 0.75, y: y - 3, width: 1.5, height: 7)
                context.fill(Path(dash), with: .color(colors.1))
            }
            context.draw(prefix, at: CGPoint(x: pivotX - halfFocus, y: middle), anchor: .trailing)
            context.draw(focus, at: CGPoint(x: pivotX, y: middle), anchor: .center)
            context.draw(suffix, at: CGPoint(x: pivotX + halfFocus, y: middle), anchor: .leading)
        }
        .frame(height: max(132, pointSize * 1.9))
    }
}

private struct ReadingQuiz: View {
    @Environment(\.dismiss) private var dismiss
    @State private var responses: [Int: Int] = [:]
    @State private var score: Double?
    @State private var result: ReadingJournalEntry?
    let passage: ReadingPassage
    let theme: ReadingTheme
    let speed: Int
    let speedRange: ClosedRange<Int>
    let finish: (Double) -> ReadingJournalEntry?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    ForEach(Array(passage.questions.enumerated()), id: \.offset) { index, question in
                        VStack(alignment: .leading, spacing: 7) {
                            Text(question.prompt)
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(Array(question.answers.enumerated()), id: \.offset) { answerIndex, answer in
                                Button {
                                    responses[index] = answerIndex
                                } label: {
                                    HStack {
                                        Text(answer)
                                        Spacer()
                                        if responses[index] == answerIndex { Image(systemName: "checkmark") }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .frame(minHeight: 44)
                                    .background(theme.rule.opacity(0.46))
                                }
                                .buttonStyle(.plain)
                                .disabled(responses[index] != nil)
                                .accessibilityAddTraits(responses[index] == answerIndex ? .isSelected : [])
                            }
                            if let answer = responses[index] {
                                if answer == question.correctIndex {
                                    Text("zipp.correct").font(.footnote).foregroundStyle(theme.secondary)
                                } else {
                                    Text("zipp.quiz.answer \(question.answers[question.correctIndex])")
                                        .font(.footnote)
                                        .foregroundStyle(theme.secondary)
                                }
                            }
                        }
                    }
                    if let score {
                        VStack(alignment: .leading, spacing: 9) {
                            Text("zipp.stats.finished").font(.headline)
                            ReadingResultValues(entry: result, percentage: (result?.comprehension ?? score) * 100)
                            if let suggestion = speedSuggestion(for: result) {
                                Text(suggestion).font(.footnote).foregroundStyle(theme.secondary)
                            }
                        }
                    } else if responses.count == passage.questions.count {
                        Button("zipp.quiz.results") {
                            let correct = passage.questions.enumerated().filter {
                                responses[$0.offset] == $0.element.correctIndex
                            }.count
                            let accuracy = Double(correct) / Double(passage.questions.count)
                            score = accuracy
                            result = finish(accuracy)
                        }
                            .buttonStyle(.borderedProminent)
                            .tint(theme.ink)
                            .foregroundStyle(theme.canvas)
                            .frame(minHeight: 44)
                    }
                }
                .frame(maxWidth: 610)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            .foregroundStyle(theme.ink)
            .background(theme.canvas)
            .navigationTitle("zipp.quiz")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("zipp.done") { dismiss() } }
        }
    }

    private func speedSuggestion(for result: ReadingJournalEntry?) -> LocalizedStringKey? {
        guard let result, let comprehension = result.comprehension else { return nil }
        if comprehension < 2.0 / 3, speed > speedRange.lowerBound {
            return "zipp.quiz.slower \(max(speedRange.lowerBound, speed - 50))"
        }
        if comprehension >= 2.0 / 3, abs(result.averageWPM - Double(speed)) <= Double(speed) * 0.12,
           speed < speedRange.upperBound {
            return "zipp.quiz.faster \(min(speedRange.upperBound, speed + 25))"
        }
        return nil
    }
}

private struct ReadingResultValues: View {
    @Environment(\.locale) private var locale

    let entry: ReadingJournalEntry?
    let percentage: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let entry {
                Text("zipp.stats.observed \(wholeNumber(entry.averageWPM))")
                Text("zipp.stats.seconds \(wholeNumber(entry.seconds))")
            }
            if let percentage {
                Text("zipp.stats.understood \(wholeNumber(percentage))")
            }
            if let effective = entry?.effectiveWPM {
                Text("zipp.stats.effective \(wholeNumber(effective))")
                    .accessibilityIdentifier("zipp.reading.effectiveWPM")
            }
        }
        .font(.subheadline.monospacedDigit())
    }

    private func wholeNumber(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0)).locale(locale))
    }
}
