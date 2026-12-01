import Combine
import RealityKit
import SwiftUI

enum BodyAtlasModel: String, CaseIterable, Identifiable {
    case skull, heart, spine, hand

    var id: Self { self }
    var resource: URL? { Bundle.main.url(forResource: rawValue, withExtension: "usdz") }
    var requiresPro: Bool { self == .heart }

    var title: LocalizedStringKey {
        switch self {
        case .skull: "Skull · 3D"
        case .heart: "Heart · 3D"
        case .spine: "Spine · 3D"
        case .hand: "Right metacarpals · 3D"
        }
    }

    var color: UIColor {
        if self == .heart {
            UIColor(red: 0.67, green: 0.32, blue: 0.35, alpha: 1)
        } else {
            UIColor(red: 0.88, green: 0.85, blue: 0.78, alpha: 1)
        }
    }
}

struct BodyAtlasModelView: View {
    let model: BodyAtlasModel
    let viewProjection: () -> Void
    @State private var turn: CGSize = .zero
    @State private var magnification = 1.0
    @State private var status: ModelStatus = .loading
    @GestureState private var drag: CGSize = .zero
    @GestureState private var pinch = 1.0

    fileprivate enum ModelStatus { case loading, ready, unavailable }

    var body: some View {
        VStack(spacing: 10) {
            if let url = model.resource, status != .unavailable {
                BodyRealityView(
                    model: model, url: url,
                    turn: .init(width: turn.width + drag.width, height: turn.height + drag.height),
                    magnification: min(2.5, max(0.5, magnification * pinch)),
                    change: { status = $0 }
                )
                .overlay {
                    if status == .loading { ProgressView("Loading model…") }
                }
                .contentShape(.rect)
                .accessibilityLabel(model.title)
                .accessibilityIdentifier(status == .ready ? "anatomia.model.ready" : "anatomia.model.loading")
                .gesture(
                    DragGesture()
                        .updating($drag) { value, state, _ in state = value.translation }
                        .onEnded { value in
                            turn.width += value.translation.width
                            turn.height += value.translation.height
                        }
                )
                .simultaneousGesture(
                    MagnifyGesture()
                        .updating($pinch) { value, state, _ in state = value.magnification }
                        .onEnded { value in
                            magnification = min(2.5, max(0.5, magnification * value.magnification))
                        }
                )
                .onTapGesture(count: 2) { turn = .zero; magnification = 1 }
            } else {
                ContentUnavailableView("3D model unavailable", systemImage: "cube")
            }
            Button("Return to the 2D atlas", action: viewProjection)
                .buttonStyle(.bordered)
            Text("app.medicalDisclaimer")
                .font(.footnote)
                .foregroundStyle(AnatomiaPalette.secondary)
        }
        .padding()
        .background(AnatomiaPalette.void)
        .navigationTitle(model.title)
    }
}

private struct BodyRealityView: UIViewRepresentable {
    let model: BodyAtlasModel
    let url: URL
    let turn: CGSize
    let magnification: Double
    let change: @MainActor (BodyAtlasModelView.ModelStatus) -> Void

    final class Coordinator {
        var object: Entity?
        var request: AnyCancellable?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        view.environment.background = .color(UIColor(red: 14/255, green: 17/255, blue: 22/255, alpha: 1))
        let anchor = AnchorEntity(world: .zero)
        let camera = PerspectiveCamera()
        camera.position = .init(0, 0, 2.35)
        anchor.addChild(camera)
        let key = DirectionalLight()
        key.light.intensity = 2_200
        key.look(at: .zero, from: .init(2, 3, 4), relativeTo: nil)
        anchor.addChild(key)
        let fill = DirectionalLight()
        fill.light.intensity = 780
        fill.look(at: .zero, from: .init(-3, -2, 2), relativeTo: nil)
        anchor.addChild(fill)
        view.scene.addAnchor(anchor)

        let coordinator = context.coordinator
        coordinator.request = Entity.loadAsync(contentsOf: url)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure = completion { change(.unavailable) }
            } receiveValue: { [weak coordinator] entity in
                let material = SimpleMaterial(color: model.color, roughness: 0.72, isMetallic: false)
                apply(material, to: entity)
                anchor.addChild(entity)
                coordinator?.object = entity
                change(.ready)
            }
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        guard let object = context.coordinator.object else { return }
        let horizontal = simd_quatf(angle: Float(turn.width) * 0.011, axis: .init(0, 1, 0))
        let vertical = simd_quatf(angle: Float(turn.height) * 0.011, axis: .init(1, 0, 0))
        object.orientation = horizontal * vertical
        object.scale = .init(repeating: Float(magnification))
    }

    private func apply(_ material: SimpleMaterial, to entity: Entity) {
        if let modelEntity = entity as? ModelEntity {
            modelEntity.model?.materials = [material]
        }
        for child in entity.children {
            apply(material, to: child)
        }
    }
}
