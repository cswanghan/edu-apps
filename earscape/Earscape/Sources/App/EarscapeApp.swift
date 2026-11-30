import AVFoundation
import EarscapeCore
import EduStore
import SwiftUI

@main
struct EarscapeApp: App {
    var body: some Scene {
        WindowGroup {
            EarscapeWorkspace()
                .preferredColorScheme(.dark)
        }
    }
}

private struct EarscapeWorkspace: View {
    @Environment(\.locale) private var locale
    private enum Tab { case listening, singing, reading, archive }

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("earscape.attempts") private var stored = Data()
    @State private var tab = Tab.listening
    @State private var audio = EarscapeTonePlayer()
    @State private var pitch = LivePitchMonitor()
    @State private var midi = MIDIInput()
    @State private var purchases = EntitlementManager(catalog: PracticePassView.catalog)
    @State private var showsPass = false
    @State private var showsNotices = false
    @State private var setResult: DailyPracticeSets?
    @State private var localDay = Calendar.current.startOfDay(for: .now)
    @State private var completedPitch = false
    @State private var hearingMode = HearingMode.interval
    @State private var focusSkill: HearingAnswer?
    @State private var exercise = HearingRound.make(.interval, advanced: false)
    @State private var direction = IntervalDirection.ascending
    @State private var wasPlayed = false
    @State private var answer: HearingAnswer?
    @State private var singingMode = SingingMode.single
    @State private var singingRoot = PitchNote(69)
    @State private var singingIndex = 0
    @State private var clef = StaffClef.treble
    @State private var readNote = PitchNote(64)
    @State private var playedKey: PitchNote?
    @State private var questionStartedAt: ContinuousClock.Instant?
    @State private var singingSeconds = 0.0

    private var attempts: [PracticeAttempt] { (try? JSONDecoder().decode([PracticeAttempt].self, from: stored)) ?? [] }
    private var pro: Bool { purchases.snapshot.isPro }
    private var today: [PracticeAttempt] { attempts.filter { Calendar.current.isDateInToday($0.time) } }
    private var answerStreak: Int { today.prefix(while: \.correct).count }
    private var practiceSets: DailyPracticeSets { DailyPracticeSets(attempts: attempts, now: localDay) }
    private var canGrade: Bool {
        QuotaGate.allowsUse(usage: practiceSets.answered, freeLimit: DailyPracticeSets.freeQuestionLimit, entitlement: purchases.snapshot)
    }
    private var singingNotes: [PitchNote] { singingMode.notes(root: singingRoot) }
    private var sungNote: PitchNote { singingNotes[min(singingIndex, singingNotes.count - 1)] }

    var body: some View {
        TabView(selection: $tab) {
            page { listening }.tabItem { Label("ears.listening", systemImage: "waveform") }.tag(Tab.listening)
            page { singing }.tabItem { Label("ears.singing", systemImage: "music.mic") }.tag(Tab.singing)
            page { reading }.tabItem { Label("ears.reading", systemImage: "music.quarternote.3") }.tag(Tab.reading)
            page { archive }.tabItem { Label("ears.archive", systemImage: "clock") }.tag(Tab.archive)
        }
        .tint(EarscapeConsole.amber)
        .onChange(of: tab) { _, next in
            audio.stop()
            questionStartedAt = next == .reading && playedKey == nil ? .now : nil
            if next != .singing { pitch.stop() }
            if next != .reading { midi.stop() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            localDay = Calendar.current.startOfDay(for: .now)
        }
        .onChange(of: scenePhase) { _, next in
            if next == .active { localDay = Calendar.current.startOfDay(for: .now) }
            if next == .background {
                questionStartedAt = nil
                pitch.stop()
                midi.stop()
                audio.suspend()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { notice in
            guard let kind = notice.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  kind == AVAudioSession.InterruptionType.began.rawValue else { return }
            pitch.stop()
            audio.suspend()
        }
        .onChange(of: pitch.frame?.isLocked) { _, locked in
            if locked == true, !completedPitch, pro {
                completedPitch = true
                singingSeconds += practiceSeconds()
                if singingIndex == singingNotes.count - 1 {
                    save(isListening: false, correct: true, isSinging: true, seconds: singingSeconds)
                }
            }
        }
        .onChange(of: pitch.status) { _, status in
            if status == .listening, tab == .singing { questionStartedAt = .now }
        }
        .onChange(of: pro) { _, unlocked in
            if !unlocked {
                pitch.stop()
                midi.stop()
                clef = .treble
                readNote = .init(64)
                playedKey = nil
                singingMode = .single
                hearingMode = .interval
                focusSkill = nil
                direction = .ascending
            }
            nextHearingRound()
        }
        .task {
            try? await purchases.refresh()
            await purchases.watchTransactions()
        }
        .sheet(isPresented: $showsPass) { PracticePassView(purchases: purchases) }
        .sheet(isPresented: $showsNotices) { licenses }
        .alert("ears.set.complete", isPresented: Binding(
            get: { setResult != nil },
            set: { if !$0 { setResult = nil } }
        ), presenting: setResult) { _ in
            Button("ears.done", role: .cancel) {}
        } message: { result in
            Text("ears.set.score \(result.completed) \(result.latestSetCorrect ?? 0)")
        }
    }

    private func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content()
                if audio.failed, tab != .archive {
                    Label("ears.audio.error", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(EarscapeConsole.amber)
                }
            }
            .frame(maxWidth: 690)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .background(EarscapeConsole.walnut.ignoresSafeArea())
        .foregroundStyle(EarscapeConsole.ivory)
        .toolbarBackground(EarscapeConsole.panel, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }

    private var listening: some View {
        VStack(alignment: .leading, spacing: 17) {
            heading(LocalizedStringKey("ears.mode.title." + hearingMode.rawValue))
            HearingModes(mode: hearingMode) { next in
                if next != .interval, !pro {
                    showsPass = true
                } else if next != hearingMode {
                    hearingMode = next
                    focusSkill = nil
                    nextHearingRound()
                }
            }
            if let focusSkill {
                HStack {
                    Text(focusSkill.displayLabel).foregroundStyle(EarscapeConsole.muted)
                    Spacer()
                    Button("ears.archive.mixed") {
                        self.focusSkill = nil
                        nextHearingRound()
                    }
                    .frame(minHeight: 44)
                }
            }
            if hearingMode == .interval {
                Picker("ears.direction", selection: $direction) {
                    ForEach(IntervalDirection.allCases, id: \.self) { item in
                        Text(LocalizedStringKey("ears.direction." + item.rawValue)).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(answer != nil)
                .onChange(of: direction) { _, next in
                    if next != .ascending && !pro {
                        direction = .ascending
                        showsPass = true
                    }
                    audio.stop()
                    wasPlayed = false
                }
            }
            if !canGrade { quotaNotice } else { setPosition(answered: answer != nil) }

            VStack(alignment: .leading, spacing: 12) {
                Label(audio.isPlaying ? "ears.playing" : "ears.listen.hint", systemImage: "speaker.wave.2")
                    .foregroundStyle(EarscapeConsole.muted)
                Button {
                    if audio.play(exercise.notes(for: direction)) {
                        wasPlayed = true
                        if answer == nil { questionStartedAt = .now }
                    }
                } label: {
                    let key = wasPlayed ? "ears.replay" : "ears.play"
                    Label(LocalizedStringKey(key), systemImage: "play.fill")
                }
                .buttonStyle(ConsoleActionStyle())
            }
            .padding(14)
            .modifier(ConsolePanel())

            HearingChoices(exercise: exercise, selection: answer, canAnswer: wasPlayed && canGrade) { item in
                guard canGrade, answer == nil else { return }
                answer = item
                save(isListening: true, correct: item == exercise.answer, heardSkill: exercise.answer)
            }
            if answer != nil {
                streakReadout
                Button("ears.next") { nextHearingRound() }
                    .buttonStyle(ConsoleActionStyle())
            }
        }
    }

    private var singing: some View {
        VStack(alignment: .leading, spacing: 15) {
            heading("ears.sing.title")
            Text("ears.sing.hint").foregroundStyle(EarscapeConsole.muted)
            Picker("ears.sing.mode", selection: $singingMode) {
                ForEach(SingingMode.allCases, id: \.self) { item in
                    Text(LocalizedStringKey("ears.sing.mode." + item.rawValue)).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .disabled(!pro)
            .onChange(of: singingMode) { _, _ in resetSingingSequence() }
            if singingNotes.count > 1 {
                Text("ears.sing.position \(singingIndex + 1) / \(singingNotes.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(EarscapeConsole.muted)
            }
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(sungNote.name)
                    .font(.system(.largeTitle, design: .monospaced, weight: .semibold))
                Text("\(sungNote.frequency(), format: .number.precision(.fractionLength(1))) Hz")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(EarscapeConsole.amber)
            }
            StaffView(target: sungNote, clef: .treble)
            Button {
                audio.play(singingNotes.map { [$0] })
            } label: {
                Label("ears.reference", systemImage: "speaker.wave.2")
            }
            .buttonStyle(ConsoleActionStyle())
            .disabled(!pitch.status.canPlayReference)
            .opacity(pitch.status.canPlayReference ? 1 : 0.5)

            if pro {
                pitchControls
                if completedPitch, singingIndex < singingNotes.count - 1 {
                    Button("ears.sing.nextNote", systemImage: "arrow.right") {
                        singingIndex += 1
                        completedPitch = false
                        pitch.changeTarget(sungNote)
                        if pitch.status == .listening { questionStartedAt = .now }
                    }
                    .buttonStyle(ConsoleActionStyle())
                }
            } else {
                Button("ears.pass.pitch", systemImage: "lock") { showsPass = true }
                    .frame(minHeight: 44)
            }
            Button("ears.change.note") {
                if let next = TrebleStaffPosition.beginnerKeys.filter({ $0 != singingRoot }).randomElement() {
                    singingRoot = next
                    resetSingingSequence()
                }
            }
            .frame(minHeight: 44)
        }
    }

    @ViewBuilder
    private var pitchControls: some View {
        switch pitch.status {
        case .listening:
            PitchMeterView(frame: pitch.frame)
            Button("ears.pitch.stop", systemImage: "stop.fill") { pitch.stop() }
                .buttonStyle(ConsoleActionStyle())
        case .permissionPending:
            ProgressView("ears.pitch.requesting").frame(minHeight: 44)
        case .denied:
            Label("ears.pitch.denied", systemImage: "mic.slash")
                .foregroundStyle(EarscapeConsole.muted)
            if let settings = URL(string: UIApplication.openSettingsURLString) {
                Button("ears.pitch.settings") { openURL(settings) }.frame(minHeight: 44)
            }
        case .unavailable, .idle:
            if pitch.status == .unavailable {
                Label("ears.pitch.unavailable", systemImage: "mic.slash")
                    .foregroundStyle(EarscapeConsole.muted)
            }
            Button("ears.pitch.start", systemImage: "mic") {
                audio.suspend()
                Task { await pitch.start(target: sungNote) }
            }
            .buttonStyle(ConsoleActionStyle())
        }
    }

    private var reading: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading("ears.reading.title")
            Text("ears.reading.hint").foregroundStyle(EarscapeConsole.muted)
            if pro {
                Picker("ears.staff.clef", selection: $clef) {
                    ForEach(StaffClef.allCases, id: \.self) { item in
                        Text(LocalizedStringKey("ears.staff.clef." + item.rawValue)).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: clef) { _, _ in nextStaffRound() }
            }
            if !canGrade { quotaNotice } else { setPosition(answered: playedKey != nil) }
            StaffView(target: readNote, clef: clef)
            EarscapePiano(octave: readNote.midi / 12 - 1, showSharps: pro, highlight: playedKey, play: playKey)
            if pro { midiControl }
            if let playedKey {
                if playedKey == readNote {
                    Label("ears.correct", systemImage: "checkmark").foregroundStyle(EarscapeConsole.mint)
                } else {
                    Text("ears.correct.note \(readNote.name)").foregroundStyle(EarscapeConsole.amber)
                }
                streakReadout
                Button("ears.next") { nextStaffRound() }.buttonStyle(ConsoleActionStyle())
            }
        }
    }

    private var midiControl: some View {
        VStack(alignment: .leading, spacing: 7) {
            Button(midi.listening ? "ears.midi.disconnect" : "ears.midi.connect", systemImage: "pianokeys") {
                if midi.listening { midi.stop() } else { midi.start(received: playKey) }
            }
            .frame(minHeight: 44)
            if midi.failed {
                Text("ears.midi.error")
            } else if midi.listening {
                if midi.sourceCount > 0 {
                    Text("ears.midi.sources \(midi.sourceCount)")
                } else {
                    Text("ears.midi.waiting")
                }
            }
        }
        .foregroundStyle(EarscapeConsole.muted)
    }

    private func setPosition(answered: Bool) -> some View {
        let progress = practiceSets
        let index = max(0, progress.answered - (answered ? 1 : 0))
        let set = index / DailyPracticeSets.length + 1
        let position = index % DailyPracticeSets.length + 1
        return Text("ears.set.position \(set) \(position)")
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(EarscapeConsole.muted)
    }

    private var quotaNotice: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ears.practice.limit").foregroundStyle(EarscapeConsole.muted)
            Button("ears.pass.title") { showsPass = true }.frame(minHeight: 44)
        }
    }

    @ViewBuilder private var streakReadout: some View {
        let streak = answerStreak
        if streak > 1 {
            Text("ears.practice.streak \(streak)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(EarscapeConsole.mint)
        }
    }

    private var archive: some View {
        let history = PracticeArchive(attempts: attempts)
        let skills = history.skills.filter { $0.skill.mode != .scale }
        let completed = attempts.filter(\.correct).count
        let rank = LocalizedStringKey(completed >= 300 ? "ears.archive.rank.performer" :
            completed >= 100 ? "ears.archive.rank.ensemble" : "ears.archive.rank.student")
        return VStack(alignment: .leading, spacing: 16) {
            heading("ears.archive")
            HStack(spacing: 16) {
                Button("ears.pass.title") { showsPass = true }.frame(minHeight: 44)
                Button("ears.notices") { showsNotices = true }.frame(minHeight: 44)
            }
            HStack(spacing: 16) {
                ZStack {
                    Circle().stroke(EarscapeConsole.muted.opacity(0.25), lineWidth: 5)
                    Circle().trim(from: 0, to: min(1, history.secondsToday / PracticeArchive.dailyGoal))
                        .stroke(EarscapeConsole.mint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: history.secondsToday >= PracticeArchive.dailyGoal ? "checkmark" : "metronome")
                        .foregroundStyle(EarscapeConsole.mint)
                }
                .frame(width: 54, height: 54)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text("ears.archive.goal \(min(300, Int(history.secondsToday)))")
                        .font(.headline.monospacedDigit())
                    Text("ears.archive.streak \(history.streak)").foregroundStyle(EarscapeConsole.muted)
                }
                Spacer(minLength: 0)
                Text(rank).font(.footnote).foregroundStyle(EarscapeConsole.amber)
            }
            .padding(14)
            .modifier(ConsolePanel())
            if !pro {
                Text("ears.set.daily \(min(DailyPracticeSets.freeSets, practiceSets.completed))")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(EarscapeConsole.muted)
            }
            if attempts.isEmpty {
                Text("ears.archive.empty").foregroundStyle(EarscapeConsole.muted)
                Button("ears.interval.title") { tab = .listening }.buttonStyle(ConsoleActionStyle())
            } else {
                Text("ears.today \(today.count)").font(.headline.monospacedDigit())
                Text("ears.results \(today.filter(\.correct).count) / \(today.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(EarscapeConsole.muted)
                if !skills.isEmpty { skillMatrix(skills) }
                ForEach(attempts.prefix(20)) { item in
                    HStack {
                        Text(item.isSinging == true ? "ears.singing" : item.isListening ? "ears.listening" : "ears.reading")
                        Spacer()
                        Text(item.time, format: .dateTime.month().day().hour().minute())
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(EarscapeConsole.muted)
                        Image(systemName: item.correct ? "checkmark" : "xmark")
                            .foregroundStyle(item.correct ? EarscapeConsole.mint : EarscapeConsole.amber)
                            .accessibilityLabel(Text(item.correct ? "ears.correct" : "ears.incorrect"))
                    }
                    .accessibilityElement(children: .combine)
                    Divider()
                }
            }
        }
    }

    private func skillMatrix(_ skills: [PracticeArchive.SkillScore]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ears.archive.skills").font(.headline).accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 10)], spacing: 10) {
                ForEach(skills) { score in
                    Button {
                        if pro {
                            focusSkill = score.skill
                            hearingMode = score.skill.mode
                            nextHearingRound()
                            tab = .listening
                        } else {
                            showsPass = true
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(score.skill.displayLabel).font(.subheadline.weight(.semibold))
                            Text("ears.results \(score.correct) / \(score.attempts)")
                                .font(.caption.monospacedDigit()).foregroundStyle(EarscapeConsole.muted)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(10)
                        .background((score.accuracy >= 2.0 / 3 ? EarscapeConsole.mint : EarscapeConsole.amber).opacity(0.15))
                        .clipShape(.rect(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var licenses: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if let privacy = EarscapeHelpPage.privacy.url(for: locale),
                       let support = EarscapeHelpPage.support.url(for: locale) {
                        Link("Privacy policy", destination: privacy).frame(minHeight: 44)
                        Link("Technical support", destination: support).frame(minHeight: 44)
                    }
                    if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                       let notice = try? String(contentsOf: url, encoding: .utf8) {
                        Text(notice)
                    }
                }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("ears.notices")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("ears.done") { showsNotices = false } }
        }
    }

    private func nextHearingRound() {
        audio.stop()
        let target = Bool.random() ? focusSkill : nil
        exercise = .make(hearingMode, advanced: pro, avoiding: exercise.answer, assessing: target)
        questionStartedAt = nil
        wasPlayed = false
        answer = nil
    }

    private func resetSingingSequence() {
        audio.stop()
        singingIndex = 0
        completedPitch = false
        singingSeconds = 0
        questionStartedAt = pitch.status == .listening ? .now : nil
        pitch.changeTarget(sungNote)
    }

    private func nextStaffRound() {
        playedKey = nil
        questionStartedAt = .now
        let notes: [PitchNote]
        if pro {
            let range = switch clef {
            case .treble: 60...79
            case .bass: 41...59
            case .grand: 45...76
            }
            notes = range.map(PitchNote.init)
        } else {
            notes = [60, 62, 64, 65, 67, 69, 71, 72, 74, 76, 77, 79].map(PitchNote.init)
        }
        if let next = notes.filter({ $0 != readNote }).randomElement() { readNote = next }
    }

    private func playKey(_ key: PitchNote) {
        audio.play([[key]])
        guard canGrade, playedKey == nil else { return }
        playedKey = key
        save(isListening: false, correct: key == readNote)
    }

    private func heading(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }

    private func practiceSeconds() -> Double {
        defer { questionStartedAt = nil }
        guard let startedAt = questionStartedAt else { return 0 }
        let elapsed = startedAt.duration(to: .now).components
        // Cap idle time on a question. Switching views or backgrounding discards the active timer.
        return min(20, Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18)
    }

    private func save(
        isListening: Bool,
        correct: Bool,
        isSinging: Bool? = nil,
        seconds: Double? = nil,
        heardSkill: HearingAnswer? = nil
    ) {
        let new = PracticeAttempt(isListening: isListening, correct: correct, isSinging: isSinging,
                                  seconds: seconds ?? practiceSeconds(), heardSkill: heardSkill)
        let updatedAttempts = [new] + attempts
        guard let updated = try? JSONEncoder().encode(updatedAttempts) else { return }
        stored = updated
        if isSinging != true {
            let result = DailyPracticeSets(attempts: updatedAttempts, now: new.time)
            if result.latestSetCorrect != nil { setResult = result }
        }
    }
}
