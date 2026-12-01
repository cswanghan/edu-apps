import AnatomiaCore
import SwiftUI

struct BodyAtlasDiagram: View {
    let viewport: BodyAtlasViewport
    let depth: Double
    let selected: Int?
    var focus: Int?
    var xray = false
    var isolated = false
    var only: Set<Int>?
    var onSelect: ((Int) -> Void)?

    @State private var camera = AnatomyCamera()
    @GestureState private var pinch = 1.0
    @GestureState private var drag = CGSize.zero

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            if size.width > 0 && size.height > 0 {
                let bounds = framing(for: size)
                let visualCamera = AnatomyCamera(
                    scale: camera.scale * pinch,
                    offset: .init(x: camera.offset.x + drag.width / size.width,
                                  y: camera.offset.y + drag.height / size.height)
                )
                atlasCanvas(size: size, bounds: bounds, camera: visualCamera)
                    .simultaneousGesture(
                        MagnifyGesture()
                            .updating($pinch) { event, value, _ in value = event.magnification }
                            .onEnded { event in
                                camera = .init(scale: camera.scale * event.magnification, offset: camera.offset)
                            }
                    )
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 10)
                            .updating($drag) { event, value, _ in value = event.translation }
                            .onEnded { event in
                                camera = .init(
                                    scale: camera.scale,
                                    offset: .init(x: camera.offset.x + event.translation.width / size.width,
                                                  y: camera.offset.y + event.translation.height / size.height)
                                )
                            }
                    )
                    .simultaneousGesture(
                        SpatialTapGesture(count: 2).exclusively(before: SpatialTapGesture())
                            .onEnded { event in
                                switch event {
                                case .first: camera = .init()
                                case let .second(tap):
                                    let point = visualCamera.unproject(.init(
                                        x: tap.location.x / size.width, y: tap.location.y / size.height
                                    ))
                                    if let item = viewport.hit(
                                        at: bounds.unproject(point), depth: depth,
                                        selected: selected, isolated: isolated, matching: only
                                    ) {
                                        onSelect?(item.id)
                                    }
                                }
                            }
                    )
            }
        }
        .background(AnatomiaPalette.void)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(AnatomiaPalette.slice, lineWidth: 1))
        .onChange(of: viewport.projection) { camera = .init() }
        .onChange(of: focus) { camera = .init() }
    }

    private func framing(for size: CGSize) -> AnatomyBounds {
        let aspect = size.width / size.height
        let focusBounds = viewport.structures.first { $0.id == focus }?.shape.bounds
        if let focusBounds {
            let framed = viewport.structures.reduce(focusBounds) { result, item in
                only?.contains(item.id) == true ? result.union(item.shape.bounds) : result
            }
            let margin = max(26, max(framed.height, framed.width) * 0.25)
            return framed.fitted(to: aspect, padding: margin)
        }
        return viewport.skin.bounds.fitted(to: aspect, padding: 28)
    }

    private func atlasCanvas(size: CGSize, bounds: AnatomyBounds, camera: AnatomyCamera) -> some View {
        let items = viewport.visible(depth: depth, selected: selected, isolated: isolated, matching: only)
        return Canvas(rendersAsynchronously: true) { context, _ in
            func path(_ shape: BodyAtlasShape) -> Path {
                Path { path in
                    for contour in shape.contours {
                        let points = contour.points.map { modelPoint -> CGPoint in
                            let point = camera.project(bounds.project(modelPoint))
                            return CGPoint(x: point.x * size.width, y: point.y * size.height)
                        }
                        path.addLines(points)
                        path.closeSubpath()
                    }
                }
            }

            if !isolated {
                let skin = path(viewport.skin)
                let opacity = depth < 1 && !xray ? 0.14 : 0.045
                context.fill(skin, with: .color(AnatomiaPalette.secondary.opacity(opacity)), style: .init(eoFill: true))
                context.stroke(skin, with: .color(AnatomiaPalette.secondary.opacity(0.22)), lineWidth: 0.8)
            }

            let selectedItem = items.first { $0.id == selected }
            for item in items where item.id != selected {
                let color = AnatomiaPalette.color(for: item.structure.system)
                let layerOpacity = item.structure.system.layer.opacity(at: depth)
                let contour = path(item.shape)
                context.fill(contour, with: .color(color.opacity((xray ? 0.07 : 0.23) * layerOpacity)), style: .init(eoFill: true))
                context.stroke(contour, with: .color(color.opacity((xray ? 0.32 : 0.8) * layerOpacity)), lineWidth: 0.8)
            }
            if let selectedItem {
                let contour = path(selectedItem.shape)
                context.fill(contour, with: .color(AnatomiaPalette.cyan.opacity(0.28)), style: .init(eoFill: true))
                context.stroke(contour, with: .color(AnatomiaPalette.cyan), style: .init(lineWidth: 2, lineJoin: .round))
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Layered anatomy diagram")
        .accessibilityIdentifier("anatomia.bodyDiagram")
    }
}

extension AnatomiaPalette {
    static func color(for system: AnatomySystem) -> Color {
        switch system {
        case .skeletal: color(for: .bone)
        case .muscular: Color(red: 0.76, green: 0.37, blue: 0.40)
        case .circulatory: color(for: .vessels)
        case .nervous: Color(red: 0.98, green: 0.75, blue: 0.14)
        case .respiratory, .digestive, .urinary, .endocrine: color(for: .organs)
        }
    }
}
