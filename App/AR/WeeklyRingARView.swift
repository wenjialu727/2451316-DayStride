import ARKit
import DayStrideCore
import RealityKit
import SwiftUI
import UIKit

/// 本周计划完成度的 AR 圆环：扫描水平桌面后锚点自动落环。
struct WeeklyRingARView: View {
    let planned: Int
    let completed: Int

    var body: some View {
        ZStack(alignment: .top) {
            ARRingContainer(planned: planned, completed: completed)
                .ignoresSafeArea()

            Text("\(completed)/\(planned) 已完成，把手机对着桌面慢慢移动，圆环会自动落下")
                .font(.caption)
                .multilineTextAlignment(.center)
                .padding(8)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                .padding()
        }
    }
}

/// ARView 容器：只负责建会话、挂平面锚点与生成方块圆环。
private struct ARRingContainer: UIViewRepresentable {
    let planned: Int
    let completed: Int

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero)

        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.horizontal]
        view.session.run(configuration)

        let anchor = AnchorEntity(plane: .horizontal, minimumBounds: [0.2, 0.2])
        anchor.addChild(Self.ringEntity(planned: planned, completed: completed))
        view.scene.addAnchor(anchor)
        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    /// 按扇区生成一圈方块：已填用强调色，未填用半透明灰。
    static func ringEntity(planned: Int, completed: Int) -> Entity {
        let root = Entity()
        let segments = RingGeometry.segments(planned: planned, completed: completed)
        guard !segments.isEmpty else { return root }

        let radius: Float = 0.12
        let boxWidth: Float = 0.03

        for segment in segments {
            let mesh = MeshResource.generateBox(width: boxWidth, height: 0.012, depth: 0.02)
            let color = segment.isFilled
                ? UIColor.systemBlue
                : UIColor.systemGray.withAlphaComponent(0.45)
            let material = SimpleMaterial(color: color, roughness: 0.7, isMetallic: false)
            let block = ModelEntity(mesh: mesh, materials: [material])

            let mid = Float((segment.startFraction + segment.endFraction) / 2) * 2 * .pi
            block.position = SIMD3<Float>(radius * sin(mid), 0, radius * cos(mid))
            block.orientation = simd_quatf(angle: mid, axis: SIMD3<Float>(0, 1, 0))
            root.addChild(block)
        }
        return root
    }
}
