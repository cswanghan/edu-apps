import AtlasGoCore
import EduGeo
import SwiftUI

struct AtlasVectorMap<Pin: View>: View {
    let center: AtlasCoordinate
    let initialZoom: Double
    let markers: [AtlasPlace]
    let route: [AtlasCoordinate]
    var smallPlaces: [AtlasPlace] = []
    var highlightedCountry: String?
    var correct = false
    var onSelect: ((AtlasCoordinate, Double) -> Void)?
    @ViewBuilder let pin: (AtlasPlace, Int) -> Pin

    @State private var zoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @GestureState private var dragging: CGSize = .zero
    @GestureState private var magnification: CGFloat = 1

    private static var projection: GeoProjection { .equirectangular }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let region = viewport(size)
            let scale = initialZoom * clampedZoom(zoom * magnification)
            let showSmallPlaces = scale < 10
            ZStack {
                Canvas(rendersAsynchronously: true) { context, _ in
                    drawWorld(in: context, region: region, size: size)
                    if showSmallPlaces {
                        for place in smallPlaces {
                            let position = position(place.coordinate, in: region, near: size.width / 2)
                            let dot = Path(ellipseIn: CGRect(x: position.x - 3, y: position.y - 3, width: 6, height: 6))
                            context.fill(dot, with: .color(AtlasPalette.paper))
                            context.stroke(dot, with: .color(AtlasPalette.brass), lineWidth: 1.25)
                        }
                    }
                    drawRoute(in: context, region: region, size: size)
                }
                .background(Color(red: 0.80, green: 0.85, blue: 0.87))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Offline world map")
                .accessibilityIdentifier("atlas.offline-map")

                ForEach(Array(markers.enumerated()), id: \.element.id) { index, place in
                    pin(place, index + 1)
                        .position(position(place.coordinate, in: region, near: size.width / 2))
                }
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text("Natural Earth")
                            .font(.caption2)
                            .padding(6)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 4))
                            .padding(8)
                    }
                }
                .allowsHitTesting(false)
            }
            .clipped()
            .contentShape(.rect)
            .simultaneousGesture(
                MagnifyGesture()
                    .updating($magnification) { gesture, state, _ in state = gesture.magnification }
                    .onEnded { gesture in zoom = clampedZoom(zoom * gesture.magnification) }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 9)
                    .updating($dragging) { gesture, state, _ in state = gesture.translation }
                    .onEnded { gesture in
                        offset.width += gesture.translation.width
                        offset.height += gesture.translation.height
                    }
            )
            .simultaneousGesture(
                SpatialTapGesture(count: 2).exclusively(before: SpatialTapGesture())
                    .onEnded { event in
                        guard region.width > 0 else { return }
                        switch event {
                        case let .first(tap):
                            let nextZoom = clampedZoom(zoom * 1.8)
                            let change = nextZoom / zoom - 1
                            offset.width += (size.width / 2 + offset.width - tap.location.x) * change
                            offset.height += (size.height / 2 + offset.height - tap.location.y) * change
                            zoom = nextZoom
                        case let .second(tap):
                            let x = (tap.location.x - region.minX) / region.width
                            let y = (tap.location.y - region.minY) / region.height
                            let coordinate = Self.projection.unproject(.init(x: x - floor(x), y: y))
                            let tolerance = showSmallPlaces ? 4.5 * 360 / region.width : 0
                            onSelect?(.init(latitude: coordinate.latitude, longitude: coordinate.longitude), tolerance)
                        }
                    }
            )
        }
    }

    private func drawWorld(in context: GraphicsContext, region: CGRect, size: CGSize) {
        let frame = CGRect(origin: .zero, size: size)
        for offset in [-1.0, 0, 1] {
            let origin = region.minX + offset * region.width
            let map = CGRect(x: origin, y: region.minY, width: region.width, height: region.height)
            guard map.intersects(frame) else { continue }
            let transform = CGAffineTransform(
                a: map.width, b: 0, c: 0, d: map.height, tx: map.minX, ty: map.minY
            )
            var grid = Path()
            for value in stride(from: 1, to: 12, by: 1) {
                let x = map.minX + map.width * Double(value) / 12
                grid.move(to: CGPoint(x: x, y: map.minY))
                grid.addLine(to: CGPoint(x: x, y: map.maxY))
            }
            for value in stride(from: 1, to: 6, by: 1) {
                let y = map.minY + map.height * Double(value) / 6
                grid.move(to: CGPoint(x: map.minX, y: y))
                grid.addLine(to: CGPoint(x: map.maxX, y: y))
            }
            context.stroke(grid, with: .color(AtlasPalette.forest.opacity(0.18)), style: StrokeStyle(lineWidth: 0.6, dash: [2, 3]))
            context.drawLayer { land in
                for neutral in AtlasOutlines.context {
                    if neutral.boundingRect.applying(transform).intersects(frame) {
                        land.fill(neutral.applying(transform), with: .color(AtlasPalette.paper), style: FillStyle(eoFill: true))
                    }
                }
                for country in AtlasOutlines.countries {
                    guard country.path.boundingRect.applying(transform).intersects(frame) else { continue }
                    let path = country.path.applying(transform)
                    let color = country.id == highlightedCountry
                        ? (correct ? AtlasPalette.emerald : AtlasPalette.brass).opacity(0.55)
                        : AtlasPalette.paper
                    land.fill(path, with: .color(color), style: FillStyle(eoFill: true))
                    land.stroke(path, with: .color(AtlasPalette.forest.opacity(0.55)), lineWidth: 0.6)
                }

                // Mask administrative lines only where the source identifies disputed land.
                land.blendMode = .sourceAtop
                for neutral in AtlasOutlines.disputed {
                    if neutral.boundingRect.applying(transform).intersects(frame) {
                        land.fill(neutral.applying(transform), with: .color(AtlasPalette.paper), style: FillStyle(eoFill: true))
                    }
                }
            }
        }
    }

    private func drawRoute(in context: GraphicsContext, region: CGRect, size: CGSize) {
        guard let first = route.first, let last = route.last, route.count == 2 else { return }
        let start = position(first, in: region, near: size.width / 2)
        var previous = start
        var connection = Path()
        connection.move(to: start)
        for coordinate in first.greatCircle(to: last).dropFirst() {
            previous = position(coordinate, in: region, near: previous.x)
            connection.addLine(to: previous)
        }
        for copy in [-1.0, 0, 1] {
            let offset = copy * region.width
            let visible = connection.offsetBy(dx: offset, dy: 0)
            context.stroke(visible, with: .color(AtlasPalette.brick), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
            let mark = Path(ellipseIn: CGRect(x: start.x + offset - 4, y: start.y - 4, width: 8, height: 8))
            context.fill(mark, with: .color(AtlasPalette.brick))
        }
    }

    private func clampedZoom(_ proposed: CGFloat) -> CGFloat {
        max(1 / initialZoom, min(18 / initialZoom, proposed))
    }

    private func viewport(_ size: CGSize) -> CGRect {
        let focus = project(center)
        let width = size.width * initialZoom * clampedZoom(zoom * magnification)
        guard width > 0 else { return .zero }
        let height = width / 2
        let x = (size.width / 2 - focus.x * width + offset.width + dragging.width)
            .truncatingRemainder(dividingBy: width)
        return CGRect(
            x: x,
            y: size.height / 2 - focus.y * height + offset.height + dragging.height,
            width: width,
            height: height
        )
    }

    private func position(_ coordinate: AtlasCoordinate, in region: CGRect, near centerX: CGFloat) -> CGPoint {
        let projected = project(coordinate)
        let x = region.minX + projected.x * region.width
        guard region.width > 0 else { return .zero }
        let offset = ((centerX - x) / region.width).rounded() * region.width
        return CGPoint(x: x + offset, y: region.minY + projected.y * region.height)
    }

    private func project(_ coordinate: AtlasCoordinate) -> GeoPoint {
        Self.projection.project(.init(longitude: coordinate.longitude, latitude: coordinate.latitude))
    }
}

private enum AtlasOutlines {
    static let countries = AtlasCatalog.worldFeatures.map { (id: $0.id, path: path($0)) }
    static let context = CountryAtlas.offline.context.map(path)
    static let disputed = CountryAtlas.offline.disputed.map(path)

    private static func path(_ feature: GeoFeature) -> Path {
        var path = Path()
        for polygon in feature.polygons {
            for ring in [polygon.outer] + polygon.holes {
                let points = ring.points.map { coordinate -> CGPoint in
                    let normalized = GeoProjection.equirectangular.project(coordinate)
                    return CGPoint(x: normalized.x, y: normalized.y)
                }
                if let first = points.first {
                    path.move(to: first)
                    path.addLines(Array(points.dropFirst()))
                    path.closeSubpath()
                }
            }
        }
        return path
    }
}
