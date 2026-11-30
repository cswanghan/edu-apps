import Charts
import SwiftUI
import ZippCore

struct ReadingTrends: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    let journal: ReadingJournal
    let pro: Bool
    let theme: ReadingTheme

    private var records: [ReadingJournalEntry] {
        pro ? journal.entries : Array(journal.entries.prefix(3))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 23) {
                    if journal.didFail {
                        Label("zipp.stats.unavailable", systemImage: "exclamationmark.circle")
                    }
                    if records.isEmpty {
                        ContentUnavailableView(
                            "zipp.stats.empty",
                            systemImage: "chart.line.uptrend.xyaxis",
                            description: Text("zipp.stats.hint")
                        )
                    } else {
                        if pro { trends }
                        else { Text("zipp.stats.free").foregroundStyle(theme.secondary) }
                        entries
                    }
                }
                .frame(maxWidth: 730, alignment: .leading)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            .background(theme.canvas)
            .foregroundStyle(theme.ink)
            .navigationTitle("zipp.stats.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("zipp.done") { dismiss() } }
        }
    }

    private var trends: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("zipp.stats.speed").font(.headline)
            Chart {
                ForEach(records.reversed()) { record in
                    LineMark(x: .value("Date", record.completedAt), y: .value("WPM", record.averageWPM))
                    PointMark(x: .value("Date", record.completedAt), y: .value("WPM", record.averageWPM))
                }
            }
            .foregroundStyle(theme.ink)
            .frame(height: 180)

            let assessed = records.filter { $0.comprehension != nil }
            if !assessed.isEmpty {
                Text("zipp.stats.comprehensionChart").font(.headline)
                Chart(assessed.reversed()) { record in
                    let score = (record.comprehension ?? 0) * 100
                    LineMark(x: .value("Date", record.completedAt), y: .value("Percent", score))
                    PointMark(x: .value("Date", record.completedAt), y: .value("Percent", score))
                }
                .chartYScale(domain: 0.0...100.0)
                .foregroundStyle(ReadingTheme.crimson)
                .frame(height: 160)
            }
        }
    }

    private var entries: some View {
        LazyVStack(alignment: .leading, spacing: 15) {
            ForEach(records) { record in
                VStack(alignment: .leading, spacing: 5) {
                    Text(record.title).font(.headline)
                    Text(record.completedAt, format: .dateTime.month().day().hour().minute())
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) { metrics(record) }
                        VStack(alignment: .leading, spacing: 5) { metrics(record) }
                    }
                    .font(.footnote.monospacedDigit())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Divider()
            }
        }
    }

    @ViewBuilder private func metrics(_ record: ReadingJournalEntry) -> some View {
        let wholeNumber = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0)).locale(locale)
        Text("zipp.stats.observed \(record.averageWPM.formatted(wholeNumber))")
        if let score = record.comprehension {
            Text("zipp.stats.understood \((score * 100).formatted(wholeNumber))")
        }
        if let effective = record.effectiveWPM {
            Text("zipp.stats.effective \(effective.formatted(wholeNumber))")
        }
    }
}
