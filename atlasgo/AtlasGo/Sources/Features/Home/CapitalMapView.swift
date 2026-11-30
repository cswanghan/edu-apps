import AtlasGoCore
import MapKit
import SwiftUI

struct CapitalMapView: View {
    @Environment(\.locale) private var locale
    @State private var round = CapitalRound(places: AtlasPlace.europeanCapitals.shuffled())
    @State private var camera: MapCameraPosition = .region(Self.europe)
    @State private var showingGuide = false

    private let markers = AtlasPlace.europeanCapitals

    private static let europe = MKCoordinateRegion(
        center: .init(latitude: 50, longitude: 9),
        span: .init(latitudeDelta: 33, longitudeDelta: 38)
    )

    var body: some View {
        Map(position: $camera, interactionModes: [.pan, .zoom]) {
            if let target = round.target {
                if case let .revealed(attempt, _) = round.feedback {
                    MapPolyline(coordinates: [attempt.coordinate.mapPoint, target.coordinate.mapPoint], contourStyle: .geodesic)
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
        .sheet(isPresented: $showingGuide) {
            NavigationStack {
                Form {
                    Section("Europe capitals") {
                        ForEach(AtlasPlace.europeanCapitals) { place in
                            LabeledContent(country(place), value: localized(place.city))
                        }
                    }
                    Section {
                        Text("Geography uses Apple Maps.")
                        if let url = Bundle.main.url(forResource: "NOTICE", withExtension: "md"),
                           let contents = try? String(contentsOf: url, encoding: .utf8) {
                            NavigationLink("Open-source and map notices") {
                                ScrollView {
                                    Text(contents)
                                        .textSelection(.enabled)
                                        .padding()
                                }
                                .navigationTitle("Open-source and map notices")
                                .navigationBarTitleDisplayMode(.inline)
                            }
                        }
                    }
                }
                .navigationTitle("Capital reference")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showingGuide = false }
                    }
                }
            }
            .tint(AtlasPalette.forest)
        }
    }

    private var question: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Europe · Capitals")
                    .font(.subheadline.weight(.medium))
                Spacer()
                if round.target != nil {
                    Text("\(round.index + 1) / \(round.places.count)")
                        .font(.footnote.monospacedDigit())
                        .accessibilityLabel(Text("Question \(round.index + 1) of \(round.places.count)"))
                }
            }
            .foregroundStyle(AtlasPalette.forest)

            if let target = round.target {
                Text("Find the capital of \(country(target))")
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
                        Label(localized(target.city), systemImage: "checkmark.circle.fill")
                            .foregroundStyle(AtlasPalette.emerald)
                        Text("Correct")
                            .font(.subheadline)
                    case let .revealed(_, distance):
                        Label(localized(target.city), systemImage: "mappin.circle.fill")
                            .foregroundStyle(AtlasPalette.forest)
                        Text(distanceLabel(distance))
                            .font(.subheadline)
                    case let .hint(_, distance):
                        Label("Try another marker", systemImage: "arrow.turn.up.right")
                            .foregroundStyle(AtlasPalette.brick)
                        Text(distanceLabel(distance))
                            .font(.subheadline)
                    case nil:
                        Text("Tap a numbered capital on the map.")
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
                                round.select(markers[index])
                            } label: {
                                Text("\(index + 1)")
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Marker \(index + 1)"))
                        }
                    }
                    .foregroundStyle(AtlasPalette.forest)
                    .background(.white.opacity(0.60), in: RoundedRectangle(cornerRadius: 6))
                }
            } else {
                Text("\(round.correctCount) of \(round.places.count) located")
                    .font(.title2.monospacedDigit().bold())
                if !round.missedPlaces.isEmpty {
                    Text(round.missedPlaces.map { localized($0.city) }.joined(separator: ", "))
                        .font(.subheadline)
                }
                Button("Practice again") {
                    round = CapitalRound(places: AtlasPlace.europeanCapitals.shuffled())
                    camera = .region(Self.europe)
                }
                .buttonStyle(AtlasActionStyle())
            }

            HStack {
                Button("Recenter", systemImage: "scope") { camera = .region(Self.europe) }
                Spacer(minLength: 6)
                Button("Reference", systemImage: "list.bullet") { showingGuide = true }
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
            round.select(place)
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
        .accessibilityLabel(answered ? Text(localized(place.city)) : Text("Marker \(number)"))
    }

    private func country(_ place: AtlasPlace) -> String {
        locale.localizedString(forRegionCode: place.id) ?? place.id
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

private struct AtlasActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(.white)
            .background(AtlasPalette.forest.opacity(configuration.isPressed ? 0.78 : 1), in: RoundedRectangle(cornerRadius: 6))
    }
}

private enum AtlasPalette {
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
