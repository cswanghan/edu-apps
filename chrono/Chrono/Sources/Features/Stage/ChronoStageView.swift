import ChronoCore
import SwiftUI

struct ChronoStageView: View {
    @Environment(\.locale) private var locale
    @State private var selected = HistoricalExhibit.events[2]
    @State private var panel: Panel?
    @State private var nearbyEvents: [HistoricalEvent] = []
    @State private var choosingLocation = false
    @ScaledMetric(relativeTo: .subheadline) private var trackLabelWidth = 60.0
    @ScaledMetric(relativeTo: .subheadline) private var trackWidth = 112.0
    @ScaledMetric(relativeTo: .subheadline) private var trackHeight = 64.0
    @ScaledMetric(relativeTo: .footnote) private var yearHeight = 20.0

    private enum Panel: Identifiable {
        case detail(HistoricalEvent)
        case search

        var id: String {
            switch self {
            case .detail(let event): event.id
            case .search: "search"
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
                    ExhibitDetailView(event: event)
                        .toolbar { dismissButton }
                case .search:
                    ExhibitSearchView { selected = $0 }
                        .toolbar { dismissButton }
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
                Text("1405–1519")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(ChronoPalette.sand)
                Text("An age of voyages")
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
                Text(String(selected.year))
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
        ScrollView {
            VStack(alignment: .leading, spacing: 15) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 8) {
                        Color.clear.frame(height: yearHeight)
                        trackLabel("World history")
                        trackLabel("China")
                    }
                    .frame(width: trackLabelWidth)
                    .padding(.leading, 16)

                    ScrollViewReader { proxy in
                        ScrollView(.horizontal) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    ForEach(HistoricalExhibit.events) { event in
                                        Text(String(event.year))
                                            .font(.footnote.monospacedDigit().weight(event == selected ? .bold : .regular))
                                            .foregroundStyle(event == selected ? ChronoPalette.bronze : ChronoPalette.sand)
                                            .frame(width: trackWidth, height: yearHeight, alignment: .leading)
                                            .id(event.id)
                                    }
                                }
                                track(.world)
                                track(.china)
                            }
                            .padding(.trailing, 16)
                        }
                        .onAppear {
                            if let previous = HistoricalExhibit.events.last(where: { $0.year < selected.year }) {
                                proxy.scrollTo(previous.id, anchor: .leading)
                            }
                        }
                        .onChange(of: selected.id) { _, id in proxy.scrollTo(id, anchor: .center) }
                    }
                }
                Divider().padding(.horizontal, 16)
                Button {
                    panel = .detail(selected)
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(selected.title.localized(locale))
                                .font(.system(.title3, design: .serif, weight: .semibold))
                            Text("Read event")
                                .font(.subheadline)
                                .foregroundStyle(ChronoPalette.bronze)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(ChronoPalette.bronze)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 18)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 12)
        }
    }

    private func open(_ event: HistoricalEvent) {
        selected = event
        panel = .detail(event)
    }

    private func trackLabel(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(ChronoPalette.sand)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: trackHeight)
            .accessibilityAddTraits(.isHeader)
    }

    private func track(_ track: HistoricalTrack) -> some View {
        HStack(spacing: 8) {
            ForEach(HistoricalExhibit.events) { event in
                if event.track == track {
                    Button {
                        selected = event
                    } label: {
                        Text(event.title.localized(locale))
                            .font(.subheadline)
                            .multilineTextAlignment(.leading)
                            .padding(8)
                            .frame(width: trackWidth, height: trackHeight, alignment: .leading)
                            .background(ChronoPalette.walnut, in: RoundedRectangle(cornerRadius: 4))
                            .overlay {
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(event == selected ? ChronoPalette.bronze : ChronoPalette.coast)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("\(event.title.localized(locale)), \(event.year, format: .number.grouping(.never))"))
                    .accessibilityAddTraits(event == selected ? .isSelected : [])
                } else {
                    Rectangle()
                        .fill(ChronoPalette.coast.opacity(0.45))
                        .frame(width: trackWidth, height: 1)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(height: trackHeight)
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

    var body: some View {
        let matches = HistoricalExhibit.search(query)
        List(matches) { event in
            NavigationLink {
                ExhibitDetailView(event: event)
                    .onAppear { onSelect(event) }
            } label: {
                LabeledContent(event.title.localized(locale), value: String(event.year))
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("\(event.year, format: .number.grouping(.never)) · \(event.place.localized(locale))")
                    .font(.subheadline.monospacedDigit())
                Text(event.title.localized(locale))
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                detail("Context", event.context)
                detail("Event", event.event)
                detail("Afterward", event.consequence)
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

private extension ExhibitText {
    func localized(_ locale: Locale) -> String {
        locale.language.languageCode?.identifier == "zh" ? chinese : english
    }
}

private extension ExhibitPoint {
    func scaled(to size: CGSize) -> CGPoint { CGPoint(x: x * size.width, y: y * size.height) }
}
