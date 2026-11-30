import AtlasGoCore
import EduGeo
import SwiftUI

struct AtlasVectorMap<Pin: View>: View {
    let center: AtlasCoordinate
    let initialZoom: Double
    let markers: [AtlasPlace]
    let route: [AtlasCoordinate]
    @ViewBuilder let pin: (AtlasPlace, Int) -> Pin

    @State private var zoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @GestureState private var dragging: CGSize = .zero
    @GestureState private var magnification: CGFloat = 1

    private static var projection: GeoProjection { .equirectangular }

    var body: some View {
        GeometryReader { proxy in
            let region = viewport(proxy.size)
            ZStack {
                Canvas(rendersAsynchronously: true) { context, _ in
                    let transform = CGAffineTransform(
                        a: region.width, b: 0, c: 0, d: region.height, tx: region.minX, ty: region.minY
                    )
                    for country in AtlasOutlines.countries {
                        let path = country.applying(transform)
                        if path.boundingRect.intersects(CGRect(origin: .zero, size: proxy.size)) {
                            context.fill(path, with: .color(AtlasPalette.paper), style: FillStyle(eoFill: true))
                            context.stroke(path, with: .color(AtlasPalette.forest.opacity(0.55)), lineWidth: 0.6)
                        }
                    }
                    if let first = route.first, let last = route.last, route.count == 2 {
                        var connection = Path()
                        connection.move(to: position(first, in: region))
                        connection.addLine(to: position(last, in: region))
                        context.stroke(connection, with: .color(AtlasPalette.brick), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                    }
                }
                .background(Color(red: 0.80, green: 0.85, blue: 0.87))

                ForEach(Array(markers.enumerated()), id: \.element.id) { index, place in
                    pin(place, index + 1)
                        .position(position(place.coordinate, in: region))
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
        }
    }

    private func clampedZoom(_ proposed: CGFloat) -> CGFloat {
        max(1 / initialZoom, min(18 / initialZoom, proposed))
    }

    private func viewport(_ size: CGSize) -> CGRect {
        let focus = project(center)
        let width = size.width * initialZoom * clampedZoom(zoom * magnification)
        let height = width / 2
        return CGRect(
            x: size.width / 2 - focus.x * width + offset.width + dragging.width,
            y: size.height / 2 - focus.y * height + offset.height + dragging.height,
            width: width,
            height: height
        )
    }

    private func position(_ coordinate: AtlasCoordinate, in region: CGRect) -> CGPoint {
        let projected = project(coordinate)
        return CGPoint(x: region.minX + projected.x * region.width, y: region.minY + projected.y * region.height)
    }

    private func project(_ coordinate: AtlasCoordinate) -> GeoPoint {
        Self.projection.project(.init(longitude: coordinate.longitude, latitude: coordinate.latitude))
    }
}

private enum AtlasOutlines {
    static let countries: [Path] = AtlasCatalog.worldFeatures.map { feature in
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
