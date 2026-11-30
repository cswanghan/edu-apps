import PhonixCore
import SwiftUI

@main
struct PhonixApp: App {
    var body: some Scene {
        WindowGroup { PhonixHome() }
    }
}

private struct PhonixHome: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("phonix.accent") private var accent = PhonixAccent.british
    @AppStorage("phonix.completed") private var completion = ""
    @State private var selection = PhonemeLesson.starters[0]
    @State private var active: PhonemeLesson?
    @State private var audio = PhonixAudio()

    private var completed: Set<String> { Set(completion.split(separator: ",").map(String.init)) }
    private var palette: PhonixPalette { PhonixPalette(scheme: scheme) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        title
                        Spacer()
                        accentPicker.frame(width: 132)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        title
                        accentPicker
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 28) {
                        matrix.frame(minWidth: 340)
                        selectedLesson.frame(minWidth: 250, idealWidth: 300)
                    }
                    VStack(alignment: .leading, spacing: 24) {
                        matrix
                        Divider()
                        selectedLesson
                    }
                }
            }
            .frame(maxWidth: 840)
            .padding(.horizontal, 22)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        .tint(palette.indigo)
        .fullScreenCover(item: $active) { lesson in
            PhonixLessonView(lesson: lesson, accent: accent) {
                completion = completed.union([lesson.id]).sorted().joined(separator: ",")
            }
        }
    }

    private var title: some View {
        Text("app.name")
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }

    private var accentPicker: some View {
        Picker("phonix.accent", selection: $accent) {
            ForEach(PhonixAccent.allCases, id: \.self) { item in
                Text(item.rawValue).tag(item)
            }
        }
        .pickerStyle(.segmented)
    }

    private var matrix: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("phonix.vowels").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Spacer()
                Text("phonix.practiced \(completed.count) / \(PhonemeLesson.starters.count)")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(palette.secondary)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 67), spacing: 8)], spacing: 8) {
                ForEach(PhonemeLesson.starters) { lesson in
                    Button {
                        selection = lesson
                        audio.speak(lesson.words[0].text, accent: accent)
                    } label: {
                        VStack(spacing: 5) {
                            Text("/\(lesson.symbol(in: accent))/")
                                .font(.system(.title2, design: .rounded, weight: .semibold))
                            Text(lesson.words[0].text)
                                .font(.caption)
                                .foregroundStyle(palette.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 76)
                        .padding(.horizontal, 3)
                        .background(palette.surface, in: .rect(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(selection == lesson ? palette.indigo : palette.line)
                        }
                        .overlay(alignment: .topTrailing) {
                            if completed.contains(lesson.id) {
                                Image(systemName: "checkmark")
                                    .font(.caption2)
                                    .foregroundStyle(palette.jade)
                                    .padding(6)
                                    .accessibilityHidden(true)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == lesson ? .isSelected : [])
                    .accessibilityValue(completed.contains(lesson.id) ? Text("phonix.complete") : Text(""))
                }
            }
        }
    }

    private var selectedLesson: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("/\(selection.symbol(in: accent))/")
                .font(.system(.largeTitle, design: .rounded, weight: .semibold))
            PhonixDiagram(pose: selection.pose, palette: palette)
                .frame(maxWidth: 380)
                .padding(10)
                .background(palette.surface, in: .rect(cornerRadius: 10))
            Text(selection.words.map(\.text).joined(separator: " · "))
                .font(.subheadline)
                .foregroundStyle(palette.secondary)
            Button("phonix.start") {
                audio.stop()
                active = selection
            }
            .buttonStyle(PhonixPrimaryButton(palette: palette))
        }
    }
}
