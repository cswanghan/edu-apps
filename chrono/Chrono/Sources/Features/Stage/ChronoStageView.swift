import ChronoCore
import SwiftUI

struct ChronoStageView: View {
    @Environment(\.locale) private var locale
    @State private var selected: HistoricalEvent

    init(initial: HistoricalEvent) {
        _selected = State(initialValue: initial)
    }
    @State private var panel: Panel?
    @State private var nearbyEvents: [HistoricalEvent] = []
    @State private var choosingLocation = false

    private enum Panel: Identifiable {
        case detail(HistoricalEvent)
        case search
        case settings
        case quiz

        var id: String {
            switch self {
            case .detail(let event): event.id
            case .search: "search"
            case .settings: "settings"
            case .quiz: "quiz"
            }
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let sideBySide = geometry.size.width >= 660 && geometry.size.width > geometry.size.height
            VStack(spacing: 0) {
                header
                if sideBySide {
                    HStack(spacing: 0) {
                        map.frame(width: geometry.size.width * 0.53)
                        Divider()
                        timeline
                    }
                } else {
                    map.frame(height: max(158, min(350, geometry.size.height * 0.42)))
                    Divider()
                    timeline
                }
            }
        }
        .background(ChronoPalette.umber.ignoresSafeArea())
        .foregroundStyle(ChronoPalette.ivory)
        .sheet(item: $panel) { panel in
            NavigationStack {
                switch panel {
                case .detail(let event):
                    ExhibitDetailView(event: event, openConnection: open)
                        .toolbar { dismissButton }
                case .search:
                    ExhibitSearchView(onSelect: { selected = $0 }, openConnection: open)
                        .toolbar { dismissButton }
                case .settings:
                    settings.toolbar { dismissButton }
                case .quiz:
                    VoyageQuizView().toolbar { dismissButton }
                }
            }
            .tint(ChronoPalette.bronze)
        }
    }

    private var dismissButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button("Done") { panel = nil }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(chronoYear(selected.year, locale: locale))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(ChronoPalette.sand)
                Text("app.name")
                    .font(.system(.title2, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer()
            Button {
                panel = .search
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(ChronoPalette.bronze)
            .accessibilityLabel("Search events")
            Button {
                panel = .quiz
            } label: {
                Image(systemName: "list.bullet.rectangle")
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(ChronoPalette.bronze)
            .accessibilityLabel("Exhibit quiz")
            Button {
                panel = .settings
            } label: {
                Image(systemName: "gearshape")
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(ChronoPalette.bronze)
            .accessibilityLabel("Exhibit settings")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(ChronoPalette.walnut)
    }

    private var map: some View {
        ExhibitMapView(selected: selected) { events in
            if events.count == 1, let event = events.first {
                open(event)
            } else if !events.isEmpty {
                nearbyEvents = events
                choosingLocation = true
            }
        }
        .confirmationDialog("Events near this point", isPresented: $choosingLocation, titleVisibility: .visible) {
            ForEach(nearbyEvents) { event in
                Button(event.title.localized(locale)) { open(event) }
            }
        }
        .overlay(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 3) {
                Text(chronoYear(selected.year, locale: locale))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(ChronoPalette.bronze)
                Text(selected.place.localized(locale))
                    .font(.headline)
            }
            .padding(10)
            .background(ChronoPalette.umber)
            .padding(12)
            .allowsHitTesting(false)
        }
    }

    private var timeline: some View {
        ChronoTimelineView(selected: $selected) {
            panel = .detail(selected)
        }
    }

    private var settings: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                let language = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
                if let privacy = URL(string: "https://eduapps-support.pages.dev/chrono/privacy" + language),
                   let support = URL(string: "https://eduapps-support.pages.dev/chrono/" + language) {
                    Link("Privacy policy", destination: privacy)
                        .frame(minHeight: 44)
                    Link("Technical support", destination: support)
                        .frame(minHeight: 44)
                }
                Text("Sources and licenses")
                    .font(.title2.weight(.semibold))
                if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let text = try? String(contentsOf: url, encoding: .utf8) {
                    Text(verbatim: text).textSelection(.enabled)
                }
            }
            .padding(20)
        }
        .navigationTitle("Exhibit settings")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func open(_ event: HistoricalEvent) {
        selected = event
        panel = .detail(event)
    }

}

private struct ExhibitMapView: View {
    let selected: HistoricalEvent
    let onSelect: ([HistoricalEvent]) -> Void

    private static let land: [[[[Double]]]] = {
        guard let url = Bundle.main.url(forResource: "NaturalEarthLand", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([[[[Double]]]].self, from: data)) ?? []
    }()

    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let coast = Path { path in
                    for polygon in Self.land {
                        for ring in polygon {
                            let vertices = ring.compactMap { coordinate -> CGPoint? in
                                guard coordinate.count == 2 else { return nil }
                                return ExhibitPoint(longitude: coordinate[0], latitude: coordinate[1]).scaled(to: size)
                            }
                            guard vertices.count >= 3 else { continue }
                            path.addLines(vertices)
                            path.closeSubpath()
                        }
                    }
                }
                context.fill(coast, with: .color(ChronoPalette.land), style: FillStyle(eoFill: true))
                context.stroke(coast, with: .color(ChronoPalette.coast), lineWidth: 0.8)
                for event in HistoricalExhibit.events {
                    let point = event.point.scaled(to: size)
                    let radius: CGFloat = event == selected ? 5 : 2.5
                    let dotRect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: dotRect), with: .color(event == selected ? ChronoPalette.bronze : ChronoPalette.sand))
                    if event == selected {
                        let outline = Path(ellipseIn: dotRect.insetBy(dx: -4, dy: -4))
                        context.stroke(outline, with: .color(ChronoPalette.bronze), lineWidth: 1)
                    }
                }
            }
            .background(ChronoPalette.walnut)
            .contentShape(.rect)
            .gesture(SpatialTapGesture().onEnded { value in
                guard geometry.size.width > 0, geometry.size.height > 0 else { return }
                let point = ExhibitPoint(x: value.location.x / geometry.size.width, y: value.location.y / geometry.size.height)
                onSelect(HistoricalExhibit.nearbyEvents(at: point, maxDistance: 0.055))
            })
            .overlay(alignment: .topTrailing) {
                Text(Self.land.isEmpty ? "Coastline unavailable" : "Natural Earth · 1:110m")
                    .font(.caption)
                    .foregroundStyle(ChronoPalette.sand)
                    .padding(10)
                    .allowsHitTesting(false)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

private struct ExhibitSearchView: View {
    @Environment(\.locale) private var locale
    @State private var query = ""
    let onSelect: (HistoricalEvent) -> Void
    let openConnection: (HistoricalEvent) -> Void

    var body: some View {
        let matches = HistoricalExhibit.search(query)
        List(matches) { event in
            NavigationLink {
                ExhibitDetailView(event: event, openConnection: openConnection)
                    .onAppear { onSelect(event) }
            } label: {
                LabeledContent(event.title.localized(locale), value: chronoYear(event.year, locale: locale))
            }
        }
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .navigationTitle("Search events")
        .searchable(text: $query, prompt: "Event, place, or year")
    }
}

private struct ExhibitDetailView: View {
    @Environment(\.locale) private var locale
    let event: HistoricalEvent
    var openConnection: ((HistoricalEvent) -> Void)?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("\(chronoYear(event.year, locale: locale)) · \(event.place.localized(locale))")
                    .font(.subheadline.monospacedDigit())
                Text(event.title.localized(locale))
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                detail("Context", event.context)
                detail("Event", event.event)
                detail("Afterward", event.consequence)
                if let graph = CausalDAG.exhibit {
                    let connections = graph.subgraph(centeredAt: event.id)
                    if !connections.isEmpty {
                        Divider()
                        Text("Causal connections")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(connections) { connection in
                            VStack(alignment: .leading, spacing: 5) {
                                if let openConnection {
                                    Button {
                                        openConnection(connection.event)
                                    } label: {
                                        Label(
                                            connection.event.title.localized(locale),
                                            systemImage: connection.depth < 0 ? "arrow.left" : "arrow.right"
                                        )
                                    }
                                } else {
                                    Text(connection.event.title.localized(locale))
                                        .font(.subheadline.weight(.semibold))
                                }
                                Text(connection.edge.explanation.localized(locale))
                                Link("Connection source", destination: connection.edge.sourceURL)
                                    .font(.caption)
                            }
                        }
                    }
                }
                if let source = event.source {
                    Link("Wikidata · \(event.id)", destination: source)
                        .foregroundStyle(ChronoPalette.ink)
                        .underline()
                }
            }
            .frame(maxWidth: 590, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(ChronoPalette.parchment)
        .foregroundStyle(ChronoPalette.ink)
        .navigationTitle("Event")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detail(_ label: LocalizedStringKey, _ value: ExhibitText) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(value.localized(locale))
                .lineSpacing(3)
        }
    }
}

private enum ChronoPalette {
    static let umber = Color(red: 28/255, green: 23/255, blue: 19/255)
    static let walnut = Color(red: 40/255, green: 33/255, blue: 27/255)
    static let land = Color(red: 54/255, green: 45/255, blue: 36/255)
    static let coast = Color(red: 92/255, green: 77/255, blue: 60/255)
    static let bronze = Color(red: 212/255, green: 175/255, blue: 106/255)
    static let ivory = Color(red: 245/255, green: 239/255, blue: 230/255)
    static let sand = Color(red: 166/255, green: 152/255, blue: 136/255)
    static let parchment = Color(red: 243/255, green: 236/255, blue: 224/255)
    static let ink = Color(red: 42/255, green: 33/255, blue: 24/255)
}

extension ExhibitText {
    func localized(_ locale: Locale) -> String {
        locale.language.languageCode?.identifier == "zh" ? chinese : english
    }
}

private extension ExhibitPoint {
    func scaled(to size: CGSize) -> CGPoint { CGPoint(x: x * size.width, y: y * size.height) }
}

private func chronoYear(_ year: Int, locale: Locale) -> String {
    year < 0 ? String(localized: "\(abs(year)) BCE", locale: locale) : String(year)
}

private struct ChronoTimelineView: View {
    @Binding var selected: HistoricalEvent
    let showDetail: () -> Void
    @Environment(\.locale) private var locale
    @State private var scale: TimelineEngine.Scale = .century
    @ScaledMetric(relativeTo: .subheadline) private var labelWidth = 68.0
    @ScaledMetric(relativeTo: .subheadline) private var cardWidth = 124.0
    @ScaledMetric(relativeTo: .subheadline) private var laneHeight = 65.0
    @ScaledMetric(relativeTo: .footnote) private var rulerHeight = 22.0

    private let engine = TimelineEngine(events: HistoricalExhibit.events)

    var body: some View {
        ScrollView {
            if let years = engine.years {
                let width = Double(years.upperBound - years.lowerBound) * scale.pointsPerYear + cardWidth
                let world = positions(years, track: .world, lanes: 3)
                let china = positions(years, track: .china, lanes: 2)
                let worldLanes = laneCount(world)
                let chinaLanes = laneCount(china)
                VStack(alignment: .leading, spacing: 12) {
                    Picker("Timeline scale", selection: $scale) {
                        Text("Millennium").tag(TimelineEngine.Scale.millennium)
                        Text("Century").tag(TimelineEngine.Scale.century)
                        Text("Decade").tag(TimelineEngine.Scale.decade)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    HStack(alignment: .top, spacing: 8) {
                        VStack(alignment: .leading, spacing: 5) {
                            Color.clear.frame(height: rulerHeight)
                            trackLabel("World history", lanes: worldLanes)
                            trackLabel("China", lanes: chinaLanes)
                        }
                        .frame(width: labelWidth)
                        .padding(.leading, 12)

                        ScrollViewReader { proxy in
                            ScrollView(.horizontal) {
                                VStack(alignment: .leading, spacing: 5) {
                                    ruler(years, width: width)
                                    track(world, width: width, lanes: worldLanes)
                                    track(china, width: width, lanes: chinaLanes)
                                }
                                .padding(.trailing, 12)
                            }
                            .onAppear { proxy.scrollTo("year-" + selected.id, anchor: .center) }
                            .onChange(of: selected.id) { _, id in proxy.scrollTo("year-" + id, anchor: .center) }
                            .onChange(of: scale) { _, _ in proxy.scrollTo("year-" + selected.id, anchor: .center) }
                        }
                    }

                    Divider().padding(.horizontal, 16)
                    Button(action: showDetail) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(selected.title.localized(locale))
                                    .font(.system(.title3, design: .serif, weight: .semibold))
                                Text("Read event")
                                    .font(.subheadline)
                                    .foregroundStyle(ChronoPalette.bronze)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("chrono.read-event")
                    .padding(.horizontal, 16)
                }
                .padding(.vertical, 12)
            }
        }
    }

    private func ruler(_ years: ClosedRange<Int>, width: Double) -> some View {
        let increment = scale == .millennium ? 500 : scale == .century ? 50 : 10
        let first = Int(ceil(Double(years.lowerBound) / Double(increment))) * increment
        let events = Array(engine.events(in: years))

        return ZStack(alignment: .topLeading) {
            ForEach(Array(stride(from: first, through: years.upperBound, by: increment)), id: \.self) { year in
                Text(chronoYear(year, locale: locale))
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(ChronoPalette.sand)
                    .fixedSize()
                    .offset(x: Double(year - years.lowerBound) * scale.pointsPerYear)
                    .accessibilityHidden(true)
            }
            HStack(spacing: 0) {
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    let prior = index == 0 ? years.lowerBound : events[index - 1].year
                    Color.clear.frame(width: Double(event.year - prior) * scale.pointsPerYear, height: rulerHeight)
                    Color.clear.frame(width: 0, height: rulerHeight)
                        .id("year-" + event.id)
                }
            }
            .accessibilityHidden(true)
        }
        .frame(width: width, height: rulerHeight, alignment: .topLeading)
    }

    private func track(_ entries: [TimelineEngine.Position], width: Double, lanes: Int) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(entries) { position in
                let event = position.event
                Button {
                    selected = event
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(chronoYear(event.year, locale: locale))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(ChronoPalette.sand)
                        Text(event.title.localized(locale))
                            .font(.subheadline)
                            .lineLimit(2)
                    }
                    .padding(8)
                    .frame(width: cardWidth, height: laneHeight - 5, alignment: .topLeading)
                    .background(ChronoPalette.walnut, in: RoundedRectangle(cornerRadius: 5))
                    .overlay {
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(event == selected ? ChronoPalette.bronze : ChronoPalette.coast)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(event == selected ? .isSelected : [])
                .offset(x: position.x, y: CGFloat(position.lane) * laneHeight)
            }
        }
        .frame(width: width, height: CGFloat(lanes) * laneHeight, alignment: .topLeading)
    }

    private func trackLabel(_ title: LocalizedStringKey, lanes: Int) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(ChronoPalette.sand)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: CGFloat(lanes) * laneHeight, alignment: .topLeading)
            .accessibilityAddTraits(.isHeader)
    }

    private func positions(_ years: ClosedRange<Int>, track: HistoricalTrack, lanes: Int) -> [TimelineEngine.Position] {
        engine.positions(in: years, track: track, scale: scale, cardWidth: cardWidth, gap: 8, maxLanes: lanes)
    }

    private func laneCount(_ entries: [TimelineEngine.Position]) -> Int {
        (entries.map(\.lane).max() ?? 0) + 1
    }
}
