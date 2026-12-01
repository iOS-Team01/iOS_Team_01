import Foundation
import SceneKit
import SwiftUI
import UIKit

/// Renders a decoded `hand3d.json` mudra mesh in SceneKit with Three.js-matched camera and PBR lighting,
/// falling back to the supplied placeholder until async decoding completes or if decoding fails.
struct MudraHand3DView<Placeholder: View>: View {
    let mudraName: String
    let yaw: Double
    let pitch: Double
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var parts: [Hand3DPart]?
    @State private var loadFailed = false

    var body: some View {
        ZStack {
            if let parts, !parts.isEmpty, !loadFailed {
                MudraHandSceneView(
                    modelKey: MudraAssets.normalizedKey(for: mudraName),
                    parts: parts,
                    yaw: yaw,
                    pitch: pitch
                )
            } else {
                placeholder()
            }
        }
        .task(id: mudraName) {
            loadFailed = false
            parts = nil
            let loaded = await MudraAssets.modelParts(for: mudraName)
            if let loaded, !loaded.isEmpty {
                parts = loaded
            } else {
                loadFailed = true
            }
        }
    }
}

// MARK: - SceneKit Representable

private struct MudraHandSceneView: UIViewRepresentable {
    let modelKey: String
    let parts: [Hand3DPart]
    let yaw: Double
    let pitch: Double

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView(frame: .zero)
        scnView.backgroundColor = .clear
        scnView.isOpaque = false
        scnView.allowsCameraControl = false
        scnView.autoenablesDefaultLighting = false
        scnView.antialiasingMode = .multisampling4X
        scnView.isUserInteractionEnabled = false

        let scene = SCNScene()
        scnView.scene = scene

        // Camera matching PerspectiveCamera(26, aspect, 0.01, 10) at (0, 0.062, 0.68) looking at (0, 0.062, 0)
        let camera = SCNCamera()
        camera.projectionDirection = .vertical
        camera.fieldOfView = 26
        camera.zNear = 0.01
        camera.zFar = 10

        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0.062, 0.68)
        scene.rootNode.addChildNode(cameraNode)
        scnView.pointOfView = cameraNode

        addLighting(to: scene.rootNode)

        // Two-axis holder centered at (0, 0.062, 0) so drag-to-rotate orbits cleanly around the mesh center
        let pitchNode = SCNNode()
        pitchNode.position = SCNVector3(0, 0.062, 0)
        let yawNode = SCNNode()
        pitchNode.addChildNode(yawNode)
        scene.rootNode.addChildNode(pitchNode)

        context.coordinator.pitchNode = pitchNode
        context.coordinator.yawNode = yawNode

        applyModelAndRotation(coordinator: context.coordinator)
        return scnView
    }

    func updateUIView(_ scnView: SCNView, context: Context) {
        applyModelAndRotation(coordinator: context.coordinator)
    }

    private func applyModelAndRotation(coordinator: Coordinator) {
        if coordinator.currentModelKey != modelKey {
            coordinator.yawNode?.childNodes.forEach { $0.removeFromParentNode() }
            if let modelNode = coordinator.modelNode(for: modelKey, parts: parts) {
                coordinator.yawNode?.addChildNode(modelNode)
            }
            coordinator.currentModelKey = modelKey
        }

        coordinator.pitchNode?.eulerAngles = SCNVector3(-Float(pitch * .pi / 180.0), 0, 0)
        coordinator.yawNode?.eulerAngles = SCNVector3(0, Float(yaw * .pi / 180.0), 0)
    }

    /// Replicates the Three.js hemisphere + 3 directional lights (key, fill, rim).
    private func addLighting(to root: SCNNode) {
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(hex: "#d8b4a0")
        ambient.intensity = 420
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        root.addChildNode(ambientNode)

        // Hemisphere sky & ground approximation
        root.addChildNode(makeDirectionalLight(hex: "#fff4ec", intensity: 420, from: SCNVector3(0, 1, 0)))
        root.addChildNode(makeDirectionalLight(hex: "#4a1410", intensity: 240, from: SCNVector3(0, -1, 0)))

        // Key, fill, and warm rim directional lights
        root.addChildNode(makeDirectionalLight(hex: "#ffffff", intensity: 1650, from: SCNVector3(0.6, 1.2, 1.6)))
        root.addChildNode(makeDirectionalLight(hex: "#ffe2cc", intensity: 550, from: SCNVector3(-1.2, 0.2, 0.8)))
        root.addChildNode(makeDirectionalLight(hex: "#ffc9a8", intensity: 1050, from: SCNVector3(-0.4, 0.8, -1.5)))
    }

    private func makeDirectionalLight(hex: String, intensity: CGFloat, from position: SCNVector3) -> SCNNode {
        let light = SCNLight()
        light.type = .directional
        light.color = UIColor(hex: hex)
        light.intensity = intensity

        let node = SCNNode()
        node.light = light
        node.position = position
        node.look(at: SCNVector3(0, 0, 0))
        return node
    }

    final class Coordinator {
        var currentModelKey: String?
        weak var pitchNode: SCNNode?
        weak var yawNode: SCNNode?

        func modelNode(for key: String, parts: [Hand3DPart]) -> SCNNode? {
            HandMeshCache.node(for: key, parts: parts)
        }
    }
}

// MARK: - Mesh Decoding & Cache

private enum HandMeshCache {
    private static var prototypeCache: [String: SCNNode] = [:]

    static func node(for key: String, parts: [Hand3DPart]) -> SCNNode? {
        if let cached = prototypeCache[key] {
            return cached.clone()
        }
        guard let built = buildCenteredNode(from: parts) else { return nil }
        prototypeCache[key] = built
        return built.clone()
    }

    private static func buildCenteredNode(from parts: [Hand3DPart]) -> SCNNode? {
        let container = SCNNode()

        var minX = Float.greatestFiniteMagnitude
        var minY = Float.greatestFiniteMagnitude
        var minZ = Float.greatestFiniteMagnitude
        var maxX = -Float.greatestFiniteMagnitude
        var maxY = -Float.greatestFiniteMagnitude
        var maxZ = -Float.greatestFiniteMagnitude

        var builtAny = false
        for part in parts {
            guard let decoded = decodeGeometry(from: part) else { continue }
            builtAny = true

            minX = min(minX, decoded.minBounds.x)
            minY = min(minY, decoded.minBounds.y)
            minZ = min(minZ, decoded.minBounds.z)
            maxX = max(maxX, decoded.maxBounds.x)
            maxY = max(maxY, decoded.maxBounds.y)
            maxZ = max(maxZ, decoded.maxBounds.z)

            let material = SCNMaterial()
            material.lightingModel = .physicallyBased
            material.diffuse.contents = UIColor(hex: part.c)
            material.roughness.contents = NSNumber(value: part.r)
            material.metalness.contents = NSNumber(value: 0.0)
            decoded.geometry.materials = [material]

            container.addChildNode(SCNNode(geometry: decoded.geometry))
        }

        guard builtAny else { return nil }

        let sizeX = max(maxX - minX, 0.0001)
        let sizeY = max(maxY - minY, 0.0001)
        let sizeZ = max(maxZ - minZ, 0.0001)
        let maxDim = max(sizeX, sizeY, sizeZ * 1.15)
        let scale = Float(0.25) / maxDim

        let centerX = (minX + maxX) * 0.5
        let centerY = (minY + maxY) * 0.5
        let centerZ = (minZ + maxZ) * 0.5

        container.scale = SCNVector3(scale, scale, scale)
        container.position = SCNVector3(-centerX * scale, -centerY * scale, -centerZ * scale)

        let root = SCNNode()
        root.addChildNode(container)
        return root
    }

    private static func decodeGeometry(from part: Hand3DPart) -> (geometry: SCNGeometry, minBounds: SIMD3<Float>, maxBounds: SIMD3<Float>)? {
        guard part.lo.count == 3,
              part.s.count == 3,
              let pData = Data(base64Encoded: part.p),
              let nData = Data(base64Encoded: part.n),
              let iData = Data(base64Encoded: part.i) else {
            return nil
        }

        let vertexCount = pData.count / 6
        guard vertexCount > 0, nData.count >= vertexCount * 3 else {
            return nil
        }

        let bytesPerIndex = part.w == 4 ? 4 : 2
        let indexCount = iData.count / bytesPerIndex
        let triangleCount = indexCount / 3
        guard triangleCount > 0 else { return nil }

        var positions = [Float](repeating: 0, count: vertexCount * 3)
        var normals = [Float](repeating: 0, count: vertexCount * 3)

        let lo0 = Float(part.lo[0]), lo1 = Float(part.lo[1]), lo2 = Float(part.lo[2])
        let s0 = Float(part.s[0]), s1 = Float(part.s[1]), s2 = Float(part.s[2])

        var minB = SIMD3<Float>(repeating: Float.greatestFiniteMagnitude)
        var maxB = SIMD3<Float>(repeating: -Float.greatestFiniteMagnitude)

        pData.withUnsafeBytes { rawP in
            let pBytes = rawP.bindMemory(to: UInt8.self)
            nData.withUnsafeBytes { rawN in
                let nBytes = rawN.bindMemory(to: UInt8.self)
                for idx in 0..<vertexCount {
                    let pOff = idx * 6
                    let q0 = UInt16(pBytes[pOff]) | (UInt16(pBytes[pOff + 1]) << 8)
                    let q1 = UInt16(pBytes[pOff + 2]) | (UInt16(pBytes[pOff + 3]) << 8)
                    let q2 = UInt16(pBytes[pOff + 4]) | (UInt16(pBytes[pOff + 5]) << 8)

                    let vx = lo0 + Float(q0) * s0
                    let vy = lo1 + Float(q1) * s1
                    let vz = lo2 + Float(q2) * s2

                    let vBase = idx * 3
                    positions[vBase] = vx
                    positions[vBase + 1] = vy
                    positions[vBase + 2] = vz

                    minB.x = min(minB.x, vx)
                    minB.y = min(minB.y, vy)
                    minB.z = min(minB.z, vz)
                    maxB.x = max(maxB.x, vx)
                    maxB.y = max(maxB.y, vy)
                    maxB.z = max(maxB.z, vz)

                    normals[vBase] = Float(Int8(bitPattern: nBytes[vBase])) / 127.0
                    normals[vBase + 1] = Float(Int8(bitPattern: nBytes[vBase + 1])) / 127.0
                    normals[vBase + 2] = Float(Int8(bitPattern: nBytes[vBase + 2])) / 127.0
                }
            }
        }

        let positionData = positions.withUnsafeBytes { Data($0) }
        let normalData = normals.withUnsafeBytes { Data($0) }

        let floatStride = MemoryLayout<Float>.stride
        let positionSource = SCNGeometrySource(
            data: positionData,
            semantic: .vertex,
            vectorCount: vertexCount,
            usesFloatComponents: true,
            componentsPerVector: 3,
            bytesPerComponent: floatStride,
            dataOffset: 0,
            dataStride: floatStride * 3
        )
        let normalSource = SCNGeometrySource(
            data: normalData,
            semantic: .normal,
            vectorCount: vertexCount,
            usesFloatComponents: true,
            componentsPerVector: 3,
            bytesPerComponent: floatStride,
            dataOffset: 0,
            dataStride: floatStride * 3
        )
        let element = SCNGeometryElement(
            data: iData,
            primitiveType: .triangles,
            primitiveCount: triangleCount,
            bytesPerIndex: bytesPerIndex
        )

        let geometry = SCNGeometry(sources: [positionSource, normalSource], elements: [element])
        return (geometry, minB, maxB)
    }
}

private extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r = CGFloat((value >> 16) & 0xFF) / 255.0
        let g = CGFloat((value >> 8) & 0xFF) / 255.0
        let b = CGFloat(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
