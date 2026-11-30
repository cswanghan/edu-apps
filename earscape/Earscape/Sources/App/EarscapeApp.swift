import EarscapeCore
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
    private enum Tab { case listening, singing, reading, archive }

    private struct Attempt: Identifiable, Codable {
        let id: UUID
        let isListening: Bool
        let correct: Bool
        let time: Date
    }

    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("earscape.attempts") private var stored = Data()
    @State private var tab = Tab.listening
    @State private var audio = EarscapeTonePlayer()
    @State private var exercise = ListeningExercise.beginner()
    @State private var direction = IntervalDirection.ascending
    @State private var wasPlayed = false
    @State private var answer: MusicalInterval?
    @State private var sungNote = PitchNote(69)
    @State private var readNote = PitchNote(64)
    @State private var playedKey: PitchNote?

    private var attempts: [Attempt] { (try? JSONDecoder().decode([Attempt].self, from: stored)) ?? [] }

    var body: some View {
        TabView(selection: $tab) {
            page { listening }
                .tabItem { Label("ears.listening", systemImage: "waveform") }
                .tag(Tab.listening)
            page { singing }
                .tabItem { Label("ears.singing", systemImage: "music.mic") }
                .tag(Tab.singing)
            page { reading }
                .tabItem { Label("ears.reading", systemImage: "music.quarternote.3") }
                .tag(Tab.reading)
            page { archive }
                .tabItem { Label("ears.archive", systemImage: "clock") }
                .tag(Tab.archive)
        }
        .tint(EarscapeConsole.amber)
        .onChange(of: tab) { _, _ in audio.stop() }
        .onChange(of: scenePhase) { _, next in
            if next == .background { audio.suspend() }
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
        VStack(alignment: .leading, spacing: 20) {
            heading("ears.interval.title")
            Picker("ears.direction", selection: $direction) {
                ForEach(IntervalDirection.allCases, id: \.self) { item in
                    Text(LocalizedStringKey("ears.direction." + item.rawValue)).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .disabled(answer != nil)
            .onChange(of: direction) { _, _ in
                audio.stop()
                wasPlayed = false
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: audio.isPlaying ? "speaker.wave.2.fill" : "speaker.wave.2")
                        .foregroundStyle(EarscapeConsole.amber)
                        .accessibilityHidden(true)
                    Text(audio.isPlaying ? "ears.playing" : "ears.listen.hint")
                        .foregroundStyle(EarscapeConsole.muted)
                }
                Button {
                    if audio.play(exercise.notes(for: direction)) { wasPlayed = true }
                } label: {
                    Label(wasPlayed ? "ears.replay" : "ears.play", systemImage: "play.fill")
                }
                .buttonStyle(ConsoleActionStyle())
            }
            .padding(14)
            .modifier(ConsolePanel())

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 10)], spacing: 10) {
                ForEach(exercise.options, id: \.self) { item in
                    Button {
                        answer = item
                        save(isListening: true, correct: item == exercise.interval)
                    } label: {
                        VStack(alignment: .leading, spacing: 7) {
                            Text(item.abbreviation)
                                .font(.system(.caption, design: .monospaced, weight: .medium))
                                .foregroundStyle(EarscapeConsole.amber)
                            Text(intervalLabel(item)).font(.body.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                        .padding(12)
                        .modifier(ConsolePanel())
                    }
                    .buttonStyle(.plain)
                    .disabled(!wasPlayed || answer != nil)
                    .accessibilityAddTraits(answer == item ? .isSelected : [])
                }
            }

            if let answer {
                if answer == exercise.interval {
                    Label("ears.correct", systemImage: "checkmark")
                        .foregroundStyle(EarscapeConsole.mint)
                } else {
                    HStack {
                        Text("ears.correct.interval")
                        Text(intervalLabel(exercise.interval)).fontWeight(.semibold)
                    }
                    .foregroundStyle(EarscapeConsole.amber)
                }
                Button("ears.next") {
                    audio.stop()
                    exercise = .beginner()
                    wasPlayed = false
                    self.answer = nil
                }
                .buttonStyle(ConsoleActionStyle())
            }
        }
    }

    private var singing: some View {
        VStack(alignment: .leading, spacing: 18) {
            heading("ears.sing.title")
            Text("ears.sing.hint").foregroundStyle(EarscapeConsole.muted)
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(sungNote.name)
                        .font(.system(.largeTitle, design: .monospaced, weight: .semibold))
                    Text("\(sungNote.frequency(), format: .number.precision(.fractionLength(1))) Hz")
                        .font(.body.monospacedDigit())
                        .foregroundStyle(EarscapeConsole.amber)
                }
                TrebleStaffView(target: sungNote)
                Button {
                    audio.play([[sungNote]])
                } label: {
                    Label("ears.reference", systemImage: "speaker.wave.2")
                }
                .buttonStyle(ConsoleActionStyle())
            }
            Button("ears.change.note") {
                audio.stop()
                let keys = TrebleStaffPosition.beginnerKeys
                if let next = keys.filter({ $0 != sungNote }).randomElement() { sungNote = next }
            }
            .frame(minHeight: 44)
        }
    }

    private var reading: some View {
        VStack(alignment: .leading, spacing: 16) {
            heading("ears.reading.title")
            Text("ears.reading.hint").foregroundStyle(EarscapeConsole.muted)
            TrebleStaffView(target: readNote)
            HStack(spacing: 4) {
                ForEach(TrebleStaffPosition.beginnerKeys, id: \.self) { key in
                    Button {
                        audio.play([[key]])
                        guard playedKey == nil else { return }
                        playedKey = key
                        save(isListening: false, correct: key == readNote)
                    } label: {
                        Text(String(key.name.prefix(1)))
                            .font(.body.monospaced().weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 84, alignment: .bottom)
                            .padding(.bottom, 9)
                            .foregroundStyle(EarscapeConsole.walnut)
                            .background(playedKey == key ? EarscapeConsole.amber : EarscapeConsole.ivory, in: .rect(cornerRadius: 5))
                    }
                    .accessibilityLabel(Text(key.name))
                    .accessibilityAddTraits(playedKey == key ? .isSelected : [])
                    .buttonStyle(.plain)
                }
            }
            if let playedKey {
                if playedKey == readNote {
                    Label("ears.correct", systemImage: "checkmark")
                        .foregroundStyle(EarscapeConsole.mint)
                } else {
                    Text("ears.correct.note \(readNote.name)").foregroundStyle(EarscapeConsole.amber)
                }
                Button("ears.next") {
                    self.playedKey = nil
                    let notes = TrebleStaffPosition.beginnerKeys.filter { $0 != readNote }
                    if let next = notes.randomElement() { readNote = next }
                }
                .buttonStyle(ConsoleActionStyle())
            }
        }
    }

    private var archive: some View {
        let today = attempts.filter { Calendar.current.isDateInToday($0.time) }
        return VStack(alignment: .leading, spacing: 16) {
            heading("ears.archive")
            if attempts.isEmpty {
                Text("ears.archive.empty").foregroundStyle(EarscapeConsole.muted)
                Button("ears.interval.title") { tab = .listening }
                    .buttonStyle(ConsoleActionStyle())
            } else {
                Text("ears.today \(today.count)")
                    .font(.headline.monospacedDigit())
                Text("ears.results \(today.filter(\.correct).count) / \(today.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(EarscapeConsole.muted)
                ForEach(attempts.prefix(20)) { item in
                    HStack {
                        Text(item.isListening ? "ears.listening" : "ears.reading")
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

    private func intervalLabel(_ value: MusicalInterval) -> LocalizedStringKey {
        LocalizedStringKey("ears.interval." + value.abbreviation)
    }

    private func heading(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }

    private func save(isListening: Bool, correct: Bool) {
        let new = Attempt(id: UUID(), isListening: isListening, correct: correct, time: .now)
        if let updated = try? JSONEncoder().encode([new] + attempts) { stored = updated }
    }
}
