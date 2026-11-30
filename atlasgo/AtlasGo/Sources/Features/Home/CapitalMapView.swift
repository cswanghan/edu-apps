import AtlasGoCore
import MapKit
import StoreKit
import SwiftUI

struct CapitalMapView: View {
    @Environment(\.locale) private var locale
    @State private var scope: AtlasPracticeScope = .europeanCapitals
    @State private var round = CapitalRound(places: CapitalMapView.places(for: .europeanCapitals))
    @State private var camera: MapCameraPosition = .region(CapitalMapView.region(for: .europeanCapitals))
    @State private var storefront: String?
    @State private var panel: Panel?
    @State private var resetVector = 0
    @State private var reviewing = false
    @AppStorage("atlasgo.practice-progress-v1") private var progressData = Data()

    private enum Panel: String, Identifiable {
        case guide, modes, flagQuiz, mistakes
        var id: Self { self }
    }

    private var markers: [AtlasPlace] {
        guard round.answers.count > 6, let target = round.target else { return round.answers.sorted { $0.id < $1.id } }
        let distractors = (1...5).map { round.answers[(round.index + $0) % round.answers.count] }
        return ([target] + distractors).sorted { $0.id < $1.id }
    }
    private var progress: AtlasProgress {
        (try? JSONDecoder().decode(AtlasProgress.self, from: progressData)) ?? AtlasProgress()
    }

    private static func places(for scope: AtlasPracticeScope) -> [AtlasPlace] {
        let candidates = scope.entries.compactMap(\.point)
        if candidates.isEmpty, scope == .europeanCapitals {
            return AtlasPlace.europeanCapitals.shuffled()
        }
        return Array(candidates.shuffled().prefix(12))
    }

    private static func region(for scope: AtlasPracticeScope) -> MKCoordinateRegion {
        switch scope {
        case .europeanCapitals:
            MKCoordinateRegion(
                center: .init(latitude: 51, longitude: 15),
                span: .init(latitudeDelta: 44, longitudeDelta: 70)
            )
        case .chinaProvinces:
            MKCoordinateRegion(
                center: .init(latitude: 34, longitude: 105),
                span: .init(latitudeDelta: 38, longitudeDelta: 58)
            )
        case .worldCapitals, .flags:
            MKCoordinateRegion(
                center: .init(latitude: 12, longitude: 0),
                span: .init(latitudeDelta: 145, longitudeDelta: 345)
            )
        }
    }

    private var useOffline: Bool {
        RegionMapCompliancePolicy.backend(
            storefront: storefront, region: locale.region?.identifier, scope: scope
        ) == .offlineVectorAtlas && !AtlasCatalog.worldFeatures.isEmpty
    }

    var body: some View {
        Group {
            if useOffline {
                let region = Self.region(for: scope)
                AtlasVectorMap(
                    center: AtlasCoordinate(latitude: region.center.latitude, longitude: region.center.longitude),
                    initialZoom: scope == .europeanCapitals ? 4.25 : 1,
                    markers: round.target == nil ? [] : markers,
                    route: route,
                    pin: mapAnswer
                )
                .id(resetVector)
            } else {
                nativeMap
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            question
                .padding(.horizontal, 16)
                .padding(.top, 4)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            response
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
        }
        .task {
            storefront = await Storefront.current?.countryCode
            for await current in Storefront.updates {
                storefront = current.countryCode
            }
        }
        .sheet(item: $panel) { panel in
            NavigationStack {
                switch panel {
                case .guide:
                    guide
                case .modes:
                    modes
                case .flagQuiz:
                    AtlasFlagPracticeView()
                case .mistakes:
                    mistakes
                }
            }
            .tint(AtlasPalette.forest)
        }
    }

    private var nativeMap: some View {
        Map(position: $camera, interactionModes: [.pan, .zoom]) {
            if round.target != nil {
                if route.count == 2 {
                    MapPolyline(coordinates: route.map(\.mapPoint), contourStyle: .geodesic)
                        .stroke(AtlasPalette.brick, style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                }
                ForEach(Array(markers.enumerated()), id: \.element.id) { index, place in
                    Annotation("", coordinate: place.coordinate.mapPoint) {
                        mapAnswer(place, number: index + 1)
                    }
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
    }

    private var route: [AtlasCoordinate] {
        guard let target = round.target else { return [] }
        switch round.feedback {
        case let .hint(attempt, _), let .revealed(attempt, _):
            return [attempt.coordinate, target.coordinate]
        default:
            return []
        }
    }

    private var guide: some View {
        List {
            Section {
                let language = locale.language.languageCode?.identifier == "zh" ? "" : "#english"
                if let privacy = URL(string: "https://eduapps-support.pages.dev/atlasgo/privacy" + language),
                   let support = URL(string: "https://eduapps-support.pages.dev/atlasgo/" + language) {
                    Link("Privacy policy", destination: privacy)
                    Link("Technical support", destination: support)
                }
            }
            Section(scopeTitle(scope)) {
                ForEach(scope.entries.sorted { $0.english < $1.english }) { entry in
                    if let place = entry.point {
                        LabeledContent(country(place), value: city(place))
                    } else {
                        Text(locale.language.languageCode?.identifier == "zh" ? entry.chinese : entry.english)
                    }
                }
            }
            Section {
                if useOffline {
                    Text("Offline map data is from Natural Earth.")
                } else {
                    Text("Geography uses Apple Maps.")
                }
                if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                   let contents = try? String(contentsOf: url, encoding: .utf8) {
                    NavigationLink("Open-source and map notices") {
                        ScrollView {
                            Text(contents).textSelection(.enabled).padding()
                        }
                        .navigationTitle("Open-source and map notices")
                        .navigationBarTitleDisplayMode(.inline)
                    }
                }
            }
        }
        .navigationTitle("Geography reference")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { panel = nil } } }
    }

    private var modes: some View {
        List {
            Section {
                ForEach(AtlasPracticeScope.allCases) { mode in
                    Button {
                        if mode == .flags {
                            panel = .flagQuiz
                        } else {
                            scope = mode
                            resetRound()
                            panel = nil
                        }
                    } label: {
                        HStack {
                            Text(scopeTitle(mode))
                            Spacer()
                            if mode == scope { Image(systemName: "checkmark") }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("atlas.mode." + mode.rawValue)
                }
            }
            Section("Progress") {
                let progress = progress
                Button { panel = .mistakes } label: {
                    LabeledContent("Mistake review", value: progress.dueMistakes(at: .now).count.formatted())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(rankTitle(progress.rank)).font(.headline)
                    Text("\(progress.experience) XP · Best streak \(progress.bestStreak)")
                        .font(.subheadline.monospacedDigit())
                    Text("\(progress.firstTryIDs.count) places found on the first try")
                        .font(.footnote)
                }
            }
        }
        .navigationTitle("Practice modes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { panel = nil } } }
    }

    private var mistakes: some View {
        let progress = progress
        let due = progress.dueMistakes(at: .now)
        let byID = Dictionary(uniqueKeysWithValues: (AtlasCatalog.countries + AtlasCatalog.provinces).map { ($0.id, $0) })
        return List {
            if due.isEmpty {
                Text("No reviews due")
                if let next = progress.mistakeCards.values.map(\.due).min() {
                    LabeledContent("Next review") {
                        Text(next, style: .relative)
                    }
                }
            } else {
                ForEach(due, id: \.id) { card in
                    if let entry = byID[card.id], let point = entry.point {
                        Button(localName(entry)) { startReview(point) }
                    }
                }
            }
        }
        .navigationTitle("Mistake review")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { panel = nil } } }
    }

    private func rankTitle(_ rank: ExplorerRank) -> LocalizedStringKey {
        switch rank {
        case .apprentice: "Apprentice Mapmaker"
        case .coastalPilot: "Coastal Pilot"
        case .continentalSurveyor: "Continental Surveyor"
        case .royalCartographer: "Royal Cartographer"
        case .worldNavigator: "World Navigator"
        case .masterNavigator: "Master Navigator"
        }
    }

    private func scopeTitle(_ scope: AtlasPracticeScope) -> LocalizedStringKey {
        switch scope {
        case .europeanCapitals: "Europe · Capitals"
        case .worldCapitals: "World · Capitals"
        case .chinaProvinces: "China · Provincial-level regions"
        case .flags: "Flags"
        }
    }

    private func resetRound() {
        reviewing = false
        round = CapitalRound(places: Self.places(for: scope))
        recenter()
    }

    private func startReview(_ target: AtlasPlace) {
        scope = target.id.hasPrefix("CN-") ? .chinaProvinces : .worldCapitals
        let distractors = scope.entries.compactMap(\.point)
            .filter { $0.id != target.id }
            .map { ($0, AtlasDistance(from: target.coordinate, to: $0.coordinate).kilometers) }
            .sorted { $0.1 < $1.1 }
            .prefix(5)
            .map(\.0)
        reviewing = true
        round = CapitalRound(places: [target], answers: [target] + distractors)
        recenter()
        panel = nil
    }

    private func select(_ place: AtlasPlace) {
        guard let target = round.target else { return }
        let firstTry = round.feedback == nil
        round.select(place)
        guard firstTry else { return }
        var progress = progress
        switch round.feedback {
        case .correct:
            progress.recordFirstTry(id: target.id, streak: round.streak, reviewing: reviewing, now: .now)
        case .hint:
            progress.recordMiss(id: target.id, now: .now)
        default:
            return
        }
        if let data = try? JSONEncoder().encode(progress) { progressData = data }
    }

    private func recenter() {
        camera = .region(Self.region(for: scope))
        resetVector += 1
    }

    private var question: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(scopeTitle(scope))
                    .font(.subheadline.weight(.medium))
                Spacer()
                if round.streak > 1 {
                    Text("×\(round.streak)")
                        .font(.footnote.monospacedDigit())
                        .accessibilityLabel(Text("Streak \(round.streak)"))
                }
                if round.target != nil {
                    Text("\(round.index + 1) / \(round.places.count)")
                        .font(.footnote.monospacedDigit())
                        .accessibilityLabel(Text("Question \(round.index + 1) of \(round.places.count)"))
                }
            }
            .foregroundStyle(AtlasPalette.forest)

            if let target = round.target {
                Text(scope == .chinaProvinces
                    ? "Find the administrative center of \(country(target))"
                    : "Find the capital of \(country(target))")
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
            } else {
                Text("Round complete")
                    .font(.system(.title2, design: .serif, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
            }
        }
        .modifier(AtlasPanel())
    }

    private var response: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let target = round.target {
                VStack(alignment: .leading, spacing: 4) {
                    switch round.feedback {
                    case .correct:
                        Label(city(target), systemImage: "checkmark.circle.fill")
                            .foregroundStyle(AtlasPalette.emerald)
                        Text("Correct")
                            .font(.subheadline)
                    case let .revealed(_, distance):
                        Label(city(target), systemImage: "mappin.circle.fill")
                            .foregroundStyle(AtlasPalette.forest)
                        Text(distanceLabel(distance))
                            .font(.subheadline)
                    case let .hint(_, distance):
                        Label("Try another marker", systemImage: "arrow.turn.up.right")
                            .foregroundStyle(AtlasPalette.brick)
                        Text(distanceLabel(distance))
                            .font(.subheadline)
                    case nil:
                        Text(scope == .chinaProvinces
                            ? "Tap a numbered administrative center on the map."
                            : "Tap a numbered capital on the map.")
                    }
                }
                .accessibilityElement(children: .combine)

                if round.isResolved {
                    Button(round.index + 1 == round.places.count ? "See results" : "Next question") {
                        round.advance()
                    }
                    .buttonStyle(AtlasActionStyle())
                } else {
                    HStack(spacing: 0) {
                        ForEach(markers.indices, id: \.self) { index in
                            Button {
                                select(markers[index])
                            } label: {
                                Text("\(index + 1)")
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Marker \(index + 1)"))
                            .accessibilityIdentifier("atlas.answer.\(index + 1)")
                        }
                    }
                    .foregroundStyle(AtlasPalette.forest)
                    .background(.white.opacity(0.60), in: RoundedRectangle(cornerRadius: 6))
                }
            } else {
                Text("\(round.correctCount) of \(round.places.count) located")
                    .font(.title2.monospacedDigit().bold())
                Text("Best streak \(round.bestStreak)")
                    .font(.subheadline.monospacedDigit())
                if !round.missedPlaces.isEmpty {
                    Text(round.missedPlaces.map(city).joined(separator: ", "))
                        .font(.subheadline)
                }
                Button("Practice again", action: resetRound)
                .buttonStyle(AtlasActionStyle())
            }

            HStack {
                Button("Recenter", systemImage: "scope", action: recenter)
                Spacer(minLength: 6)
                Button("Practice modes", systemImage: "map") { panel = .modes }
                Spacer(minLength: 6)
                Button("Reference", systemImage: "list.bullet") { panel = .guide }
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.borderless)
            .tint(AtlasPalette.forest)
        }
        .modifier(AtlasPanel())
    }

    private func mapAnswer(_ place: AtlasPlace, number: Int) -> some View {
        let answered = round.isResolved && place == round.target
        let missed: Bool = switch round.feedback {
        case let .hint(attempt, _), let .revealed(attempt, _): attempt == place
        default: false
        }

        return Button {
            select(place)
        } label: {
            Group {
                if answered {
                    Image(systemName: "checkmark")
                } else if missed {
                    Image(systemName: "xmark")
                } else {
                    Text("\(number)")
                        .monospacedDigit()
                }
            }
            .font(.subheadline.weight(.semibold))
            .frame(width: 32, height: 32)
            .foregroundStyle(answered || missed ? .white : AtlasPalette.forest)
            .background(answered ? AtlasPalette.emerald : missed ? AtlasPalette.brick : AtlasPalette.paper, in: Circle())
            .overlay { Circle().strokeBorder(answered || missed ? .white : AtlasPalette.brass, lineWidth: 1.5) }
            .padding(6)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(round.isResolved)
        .accessibilityLabel(answered ? Text(city(place)) : Text("Marker \(number)"))
    }

    private func country(_ place: AtlasPlace) -> String {
        if let entry = scope.entries.first(where: { $0.id == place.id }) {
            return localName(entry)
        }
        return locale.localizedString(forRegionCode: place.id) ?? place.id
    }

    private func localName(_ entry: AtlasCatalogEntry) -> String {
        locale.language.languageCode?.identifier == "zh" ? entry.chinese : entry.english
    }

    private func city(_ place: AtlasPlace) -> String {
        if locale.language.languageCode?.identifier == "zh",
           let center = scope.entries.first(where: { $0.id == place.id })?.capital?.chinese,
           !center.isEmpty {
            return center
        }
        return localized(place.city)
    }

    private func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), locale: locale)
    }

    private func distanceLabel(_ distance: AtlasDistance) -> String {
        let direction = localized(distance.direction.rawValue)
        let kilometers = distance.kilometers.formatted(.number.precision(.fractionLength(0)).locale(locale))
        return String(localized: "\(direction) · \(kilometers) km", locale: locale)
    }
}

private struct AtlasPanel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(15)
            .frame(maxWidth: 440, alignment: .leading)
            .background(AtlasPalette.paper, in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(AtlasPalette.hairline)
                    .allowsHitTesting(false)
            }
            .foregroundStyle(AtlasPalette.ink)
    }
}

struct AtlasActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(.white)
            .background(AtlasPalette.forest.opacity(configuration.isPressed ? 0.78 : 1), in: RoundedRectangle(cornerRadius: 6))
    }
}

enum AtlasPalette {
    static let paper = Color(red: 248 / 255, green: 243 / 255, blue: 232 / 255)
    static let hairline = Color(red: 220 / 255, green: 210 / 255, blue: 190 / 255)
    static let forest = Color(red: 47 / 255, green: 82 / 255, blue: 73 / 255)
    static let ink = Color(red: 35 / 255, green: 43 / 255, blue: 39 / 255)
    static let brass = Color(red: 196 / 255, green: 139 / 255, blue: 40 / 255)
    static let emerald = Color(red: 46 / 255, green: 125 / 255, blue: 91 / 255)
    static let brick = Color(red: 184 / 255, green: 67 / 255, blue: 54 / 255)
}

private extension AtlasCoordinate {
    var mapPoint: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}
