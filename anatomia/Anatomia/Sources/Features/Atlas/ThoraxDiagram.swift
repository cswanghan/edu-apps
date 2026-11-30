import AnatomiaCore
import SwiftUI

struct ThoraxDiagram: View {
    let atlas: ThoraxAtlas
    let depth: Double
    let selectedID: Int?
    var xray = false
    var isolate = false
    var onSelect: ((Int) -> Void)?

    @State private var camera = AnatomyCamera()
    @GestureState private var magnification = 1.0
    @GestureState private var drag = CGSize.zero

    var body: some View {
        Canvas { context, size in
            let camera = visibleCamera(length: size.width)
            for structure in atlas.structures.reversed() {
                let opacity = atlas.renderingOpacity(
                    for: structure, depth: depth, selectedID: selectedID ?? -1, xray: xray, isolate: isolate
                )
                guard opacity > 0 else { continue }
                let selected = structure.id == selectedID
                let color = AnatomiaPalette.color(for: structure.layer)
                for contour in structure.contours {
                    let path = Path { path in
                        path.addLines(contour.points.map { point in
                            let projected = camera.project(point)
                            return CGPoint(x: projected.x * size.width, y: projected.y * size.height)
                        })
                        if contour.isClosed { path.closeSubpath() }
                    }
                    if contour.isClosed && (!xray || selected) {
                        context.fill(path, with: .color(color.opacity(opacity * (selected ? 0.40 : 0.17))))
                    }
                    context.stroke(
                        path, with: .color((selected ? AnatomiaPalette.cyan : color).opacity(opacity)),
                        style: StrokeStyle(lineWidth: selected ? 2.5 : 1.4, lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 530)
        .clipped()
        .frame(maxWidth: .infinity)
        .background(AnatomiaPalette.slice, in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .top) {
            HStack {
                Text(leftAxis)
                Spacer()
                Text(rightAxis)
            }
            .font(.caption.monospaced())
            .foregroundStyle(AnatomiaPalette.secondary)
            .padding(12)
            .allowsHitTesting(false)
        }
        .overlay {
            GeometryReader { geometry in
                let length = min(geometry.size.width, geometry.size.height)
                Rectangle()
                    .fill(.clear)
                    .contentShape(.rect)
                    .frame(width: length, height: length)
                    .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                    .gesture(taps(length: length))
                    .simultaneousGesture(pinch)
                    .simultaneousGesture(pan(length: length), including: camera.scale > 1 ? .all : .none)
            }
        }
        .onChange(of: atlas.projection) {
            camera = AnatomyCamera()
        }
        .accessibilityHidden(true)
    }

    private func visibleCamera(length: Double) -> AnatomyCamera {
        let side = max(1, length)
        return AnatomyCamera(
            scale: camera.scale * magnification,
            offset: .init(x: camera.offset.x + drag.width / side, y: camera.offset.y + drag.height / side)
        )
    }

    private func taps(length: Double) -> some Gesture {
        SpatialTapGesture(count: 2)
            .exclusively(before: SpatialTapGesture())
            .onEnded { choice in
                switch choice {
                case .first:
                    camera = AnatomyCamera()
                case .second(let tap):
                    guard length > 0, let onSelect else { return }
                    let point = AnatomyPoint(x: tap.location.x / length, y: tap.location.y / length)
                    let unprojected = visibleCamera(length: length).unproject(point)
                    if let structure = atlas.hit(at: unprojected, depth: depth, selectedID: selectedID ?? -1, isolate: isolate) {
                        onSelect(structure.id)
                    }
                }
            }
    }

    private var pinch: some Gesture {
        MagnifyGesture()
            .updating($magnification) { value, scale, _ in scale = value.magnification }
            .onEnded { value in
                camera = AnatomyCamera(scale: camera.scale * value.magnification, offset: camera.offset)
            }
    }

    private func pan(length: Double) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($drag) { value, translation, _ in translation = value.translation }
            .onEnded { value in
                let side = max(1, length)
                camera = AnatomyCamera(
                    scale: camera.scale,
                    offset: .init(
                        x: camera.offset.x + value.translation.width / side,
                        y: camera.offset.y + value.translation.height / side
                    )
                )
            }
    }

    private var leftAxis: String {
        switch atlas.projection {
        case .anterior: "R"
        case .posterior: "L"
        case .rightLateral: "A"
        }
    }

    private var rightAxis: String {
        switch atlas.projection {
        case .anterior: "L"
        case .posterior: "R"
        case .rightLateral: "P"
        }
    }

}
