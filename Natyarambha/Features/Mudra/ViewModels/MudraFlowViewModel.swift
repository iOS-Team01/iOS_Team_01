//
//  MudraFlowViewModel.swift
//  Natyarambha
//

import SwiftUI
import AVFoundation
import QuartzCore
import Observation

@Observable
final class MudraFlowViewModel {
    let families: [MudraFamily]

    var familyIndex: Int = 0
    var selectedIndices: [Int] = [0, 0]
    var currentViniyogaIndex: Int = 0

    // Search
    var searchQuery: String = ""
    var isSearchFocused: Bool = false

    // 3D Hand Model
    var handYaw: Double = 0
    var handPitch: Double = 0
    private var lastHandInteraction: Double = 0

    // Viniyoga reading & celebration
    var isBurstVisible: Bool = false

    static let requiredPracticeAccuracy: Double = 90.0
    static let requiredHoldSeconds: Double = 5.0

    // Camera Practice State
    var cameraAccuracy: Double = 0
    var cameraHoldSeconds: Double = 0
    var isCameraPracticeSuccess: Bool = false
    var isCameraPermissionVisible: Bool = false
    var hasCameraPermission: Bool = false
    private var cameraTask: Task<Void, Never>?

    // Live detection (MediaPipe landmarks + Core ML). Mudras the models don't cover use the simulation fallback.
    private var detector: MudraPracticeDetector?
    private var isLiveDetection: Bool = false
    private var activeTargetID: String?
    private var detectionTip: String?
    private var matchStartTime: Double?

    var cameraHoldProgress: Double {
        min(1.0, max(0.0, cameraHoldSeconds / Self.requiredHoldSeconds))
    }

    // Live recognition state shown on the practice screen.
    private(set) var cameraCaptureSession: AVCaptureSession?
    private(set) var trackedHands: [TrackedHand] = []
    private(set) var detectionFrameSize: CGSize = .zero
    private(set) var detectionStatus: MudraDetectionUpdate.Status = .scanning
    private(set) var detectedMudraID: String?
    private(set) var leftHandComponent: HandComponentStatus?
    private(set) var rightHandComponent: HandComponentStatus?

    private weak var navigator: MudraNavigating?
    private let progress: ProgressStore
    private let toasts: ToastCenter
    private let sheets: SheetCenter
    private let sound: SoundPlaying
    private let haptics: HapticPlaying

    // Globe Physics
    struct Vec3 { var x: Double, y: Double, z: Double }
    typealias Mat3 = ((Double, Double, Double), (Double, Double, Double), (Double, Double, Double))

    var rotationMatrices: [Mat3]
    var globePositions: [[Vec3]]
    private var globeTween: GlobeTween?
    private var globeTicker: FrameTicker?
    var globeVelocity: CGPoint = .zero
    var isInertia: Bool = false

    init(
        families: [MudraFamily],
        navigator: MudraNavigating,
        progress: ProgressStore,
        toasts: ToastCenter,
        sheets: SheetCenter,
        sound: SoundPlaying,
        haptics: HapticPlaying
    ) {
        self.families = families
        self.navigator = navigator
        self.progress = progress
        self.toasts = toasts
        self.sheets = sheets
        self.sound = sound
        self.haptics = haptics

        // Bells hang from the globe's horizontal rope rings.
        self.globePositions = families.map { Self.ropePositions(count: $0.mudras.count) }

        let identity: Mat3 = (
            (1, 0, 0),
            (0, 1, 0),
            (0, 0, 1)
        )
        self.rotationMatrices = [identity, identity]

        // Initial orientation towards first mudra
        for f in 0..<families.count {
            if let firstPos = self.globePositions[safe: f]?.first {
                self.rotationMatrices[f] = Self.rotateTo(identity, target: firstPos)
            }
        }
    }

    /// Latitudes (degrees) of the horizontal rope rings bells hang from,
    /// top to bottom. Must match the parallels drawn by the globe view.
    static let ropeLatitudes: [Double] = [60, 30, 0, -30, -60]

    /// Spreads `count` bells over the rope rings in proportion to each ring's
    /// length, staggering the rows so bells don't line up vertically. Order
    /// runs top ring first, left to right, so neighbours in the list are
    /// neighbours on the globe.
    static func ropePositions(count: Int) -> [Vec3] {
        guard count > 0 else { return [] }
        let weights = ropeLatitudes.map { cos($0 * .pi / 180) }
        let total = weights.reduce(0, +)
        let exact = weights.map { Double(count) * $0 / total }
        var rows = exact.map { Int($0) }
        // Largest remainder, so the rows add up to `count`.
        let order = exact.indices.sorted { exact[$0] - Double(rows[$0]) > exact[$1] - Double(rows[$1]) }
        for i in order.prefix(count - rows.reduce(0, +)) { rows[i] += 1 }

        var positions: [Vec3] = []
        for (row, lat) in ropeLatitudes.enumerated() where rows[row] > 0 {
            let phi = lat * .pi / 180
            let n = rows[row]
            let phase = Double(row % 2) * .pi / Double(n)
            for j in 0..<n {
                let t = phase + Double(j) / Double(n) * 2 * .pi
                positions.append(Vec3(x: cos(phi) * sin(t), y: sin(phi), z: cos(phi) * cos(t)))
            }
        }
        return positions
    }

    var mode: LearningMode { navigator?.mode ?? .learn }
    var isLearn: Bool { mode == .learn }

    var currentFamily: MudraFamily {
        families[min(familyIndex, families.count - 1)]
    }

    var selectedIndex: Int {
        get { selectedIndices[min(familyIndex, selectedIndices.count - 1)] }
        set { selectedIndices[min(familyIndex, selectedIndices.count - 1)] = newValue }
    }

    var currentMudra: Mudra {
        currentFamily.mudras[selectedIndex]
    }

    var currentKey: MudraKey {
        MudraKey(family: familyIndex, index: selectedIndex)
    }

    var currentViniyoga: Viniyoga {
        let v = currentMudra.viniyogas
        return v[min(currentViniyogaIndex, v.count - 1)]
    }

    var isReadSetForCurrentMudra: Set<Int> {
        progress.readSet(for: currentKey)
    }

    var isAllViniyogasRead: Bool {
        isReadSetForCurrentMudra.count == currentMudra.viniyogas.count
    }

    func isMudraCompletedOrPracticed(family: Int, index: Int) -> Bool {
        progress.isLearnedOrPracticed(MudraKey(family: family, index: index))
    }

    var searchHits: [(Int, Mudra)] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return [] }
        return currentFamily.mudras.enumerated()
            .filter { $0.element.name.lowercased().contains(q) || $0.element.meaning.lowercased().contains(q) }
            .prefix(8)
            .map { ($0.offset, $0.element) }
    }

    // MARK: - Navigation

    func toggleMode() {
        navigator?.toggleMode()
    }

    func back() {
        navigator?.popMudra()
    }

    func openFamily(_ index: Int) {
        haptics.tap()
        familyIndex = index
        searchQuery = ""
        isSearchFocused = false
        navigator?.pushMudra(.globe)
    }

    func openSelectedMudra() {
        if isLearn {
            handYaw = 0
            handPitch = 0
            lastHandInteraction = CACurrentMediaTime()
            navigator?.pushMudra(.detail)
        } else {
            openCamera()
        }
    }

    func openViniyoga(_ index: Int) {
        currentViniyogaIndex = index
        sheets.dismiss()
        navigator?.pushMudra(.viniyoga(index))
    }

    /// `false` for mudras the detection models don't cover yet (Tripataka, Sandamsha, Dola, Utsanga).
    var isPracticeAvailable: Bool {
        isPracticeAvailable(at: selectedIndex)
    }

    private func isPracticeAvailable(at index: Int) -> Bool {
        guard currentFamily.mudras.indices.contains(index) else { return false }
        return MudraPracticeDetector.taxonomyID(forMudraNamed: currentFamily.mudras[index].name) != nil
    }

    func openCamera() {
        guard isPracticeAvailable else {
            haptics.tap()
            toasts.show("\(currentMudra.name) practice is coming soon")
            return
        }
        sheets.dismiss()
        resetCameraPracticeState()
        if AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
            hasCameraPermission = true
        }
        isCameraPermissionVisible = !hasCameraPermission
        navigator?.presentMudraCamera()
        if hasCameraPermission {
            startCameraSimulation()
        }
    }

    func allowCamera() {
        hasCameraPermission = true
        isCameraPermissionVisible = false
        startCameraSimulation()
    }

    func denyCamera() {
        isCameraPermissionVisible = false
        navigator?.dismissCover()
        toasts.show("Camera is off. Turn it on in Settings to practice.")
    }

    func closeCamera() {
        stopCameraSimulation()
        resetCameraPracticeState()
        cameraCaptureSession = nil
        navigator?.dismissCover()
    }

    func setCameraCaptureRotationAngle(_ angle: CGFloat) {
        detector?.setCaptureRotationAngle(angle)
    }

    // MARK: - Viniyoga Actions

    func toggleCurrentViniyogaRead() {
        let currentlyRead = isReadSetForCurrentMudra.contains(currentViniyogaIndex)
        progress.setRead(!currentlyRead, viniyoga: currentViniyogaIndex, of: currentKey)

        if !currentlyRead {
            haptics.success()
            if isAllViniyogasRead {
                sound.chime()
                withAnimation(.easeIn(duration: 0.3)) {
                    isBurstVisible = true
                }
            } else {
                toasts.show("Marked as read")
            }
        } else {
            toasts.show("Marked as unread")
        }
    }

    func completeLesson() {
        progress.completeLesson(currentKey, name: currentMudra.name)
        navigator?.popToMudraGlobe()
        toasts.show("\(currentMudra.name) lesson complete")
    }

    // MARK: - Sheets

    func showInfo() {
        sheets.present("About mudras") { MudraInfoSheet() }
    }

    func showMudraList() {
        let completed = Set(currentFamily.mudras.indices.filter {
            isMudraCompletedOrPracticed(family: familyIndex, index: $0)
        })
        sheets.present("\(currentFamily.key) mudras") {
            MudraListSheet(
                family: currentFamily,
                selectedIndex: selectedIndex,
                completedIndices: completed
            ) { [weak self] i in
                self?.selectMudra(i)
                self?.sheets.dismiss()
            }
        }
    }

    func showViniyogaList() {
        sheets.present("\(currentMudra.name) · Viniyogas") {
            ViniyogaListSheet(
                mudra: currentMudra,
                familyIndex: familyIndex,
                readIndices: isReadSetForCurrentMudra
            ) { [weak self] j in
                self?.openViniyoga(j)
            }
        }
    }

    func showReferenceSheet() {
        sheets.present(currentMudra.name) {
            MudraReferenceSheet(mudra: currentMudra, isDoubleHand: currentFamily.isDoubleHand)
        }
    }

    // MARK: - Selection

    func selectMudra(_ index: Int, animated: Bool = true) {
        guard index >= 0, index < currentFamily.mudras.count else { return }
        if index != selectedIndex {
            haptics.tick()
        }
        selectedIndex = index
        let targetPos = globePositions[familyIndex][index]
        rotateGlobeTo(targetPos, animated: animated)
    }

    func selectNextMudra() {
        selectMudra(selectedIndex + 1)
    }

    func selectPreviousMudra() {
        selectMudra(selectedIndex - 1)
    }

    // MARK: - Camera Practice

    var cameraCoachingText: String {
        if cameraAccuracy >= Self.requiredPracticeAccuracy {
            let remaining = max(0, Self.requiredHoldSeconds - cameraHoldSeconds)
            return String(format: "Hold steady… %.1f s left", remaining)
        }
        if isLiveDetection, let tip = detectionTip {
            return tip
        }
        if cameraAccuracy < 5 {
            return "Show your hand to the camera"
        } else if cameraAccuracy < 45 {
            return "Straighten your fingers"
        } else if cameraAccuracy < 80 {
            return "Bend your index finger a little"
        } else {
            return "Almost there. Hold still"
        }
    }

    func startCameraSimulation() {
        stopCameraSimulation()
        resetCameraPracticeState()
        if let targetID = MudraPracticeDetector.taxonomyID(forMudraNamed: currentMudra.name) {
            startLiveDetection(targetID: targetID)
            return
        }
        cameraTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self, !Task.isCancelled else { return }

                if !self.isCameraPracticeSuccess {
                    if self.cameraAccuracy < 96 {
                        self.cameraAccuracy += Double.random(in: 1.2...2.6)
                    } else {
                        self.cameraAccuracy = 96
                        self.cameraHoldSeconds = min(Self.requiredHoldSeconds, self.cameraHoldSeconds + 0.1)
                        if self.cameraHoldSeconds >= Self.requiredHoldSeconds {
                            self.triggerPracticeSuccess()
                        }
                    }
                }
            }
        }
    }

    func stopCameraSimulation() {
        cameraTask?.cancel()
        cameraTask = nil
        stopLiveDetection()
    }

    // MARK: - Live Detection

    private func startLiveDetection(targetID: String) {
        let detector = self.detector ?? MudraPracticeDetector()
        self.detector = detector
        isLiveDetection = true
        activeTargetID = targetID
        detectionTip = nil
        matchStartTime = nil
        cameraCaptureSession = detector.captureSession

        detector.start(
            targetID: targetID,
            onUpdate: { [weak self] update in
                Task { @MainActor [weak self] in
                    self?.applyDetection(update)
                }
            },
            onUnavailable: { [weak self] in
                Task { @MainActor [weak self] in
                    self?.handleCameraUnavailable()
                }
            }
        )
    }

    private func stopLiveDetection() {
        isLiveDetection = false
        activeTargetID = nil
        detectionTip = nil
        matchStartTime = nil
        trackedHands = []
        detectionStatus = .scanning
        detectedMudraID = nil
        leftHandComponent = nil
        rightHandComponent = nil
        detector?.stop()
    }

    private func resetCameraPracticeState() {
        cameraAccuracy = 0
        cameraHoldSeconds = 0
        matchStartTime = nil
        isCameraPracticeSuccess = false
        detectionTip = nil
        trackedHands = []
        detectionStatus = .scanning
        detectedMudraID = nil
        leftHandComponent = nil
        rightHandComponent = nil
    }

    private func applyDetection(_ update: MudraDetectionUpdate) {
        guard isLiveDetection, !isCameraPracticeSuccess, update.targetID == activeTargetID else { return }

        let now = CACurrentMediaTime()

        cameraAccuracy = update.accuracy
        detectionTip = update.tip
        trackedHands = update.hands
        detectionFrameSize = update.frameSize
        detectionStatus = update.status
        detectedMudraID = update.detectedMudraID
        leftHandComponent = update.leftComponent
        rightHandComponent = update.rightComponent

        // Require >= 90% accuracy held continuously for 5.0 seconds.
        if update.isMatch && update.accuracy >= Self.requiredPracticeAccuracy {
            if let start = matchStartTime {
                let held = now - start
                cameraHoldSeconds = min(Self.requiredHoldSeconds, held)
                if held >= Self.requiredHoldSeconds {
                    triggerPracticeSuccess()
                }
            } else {
                matchStartTime = now
                cameraHoldSeconds = 0
            }
        } else {
            matchStartTime = nil
            cameraHoldSeconds = 0
        }
    }

    private func handleCameraUnavailable() {
        guard isLiveDetection else { return }
        stopLiveDetection()
        resetCameraPracticeState()
        cameraCaptureSession = nil
        hasCameraPermission = false
        navigator?.dismissCover()
        toasts.show("Camera is off. Turn it on in Settings to practice.")
    }

    private func triggerPracticeSuccess() {
        let finalAccuracy = max(cameraAccuracy, Self.requiredPracticeAccuracy)
        stopLiveDetection()
        cameraAccuracy = finalAccuracy
        cameraHoldSeconds = Self.requiredHoldSeconds
        isCameraPracticeSuccess = true
        sound.chime()
        haptics.success()
        progress.markPracticed(currentKey, name: currentMudra.name)
    }

    func retakePractice() {
        resetCameraPracticeState()
        startCameraSimulation()
    }

    func skipPractice() {
        haptics.tap()
        let skippedName = currentMudra.name
        if let nextIndex = nextAvailablePracticeIndex(after: selectedIndex, wrapping: true) {
            selectMudra(nextIndex, animated: false)
            switchPracticeTarget()
            toasts.show("Skipped \(skippedName)")
        } else {
            closeCamera()
            toasts.show("Skipped \(skippedName)")
        }
    }

    func practiceNextMudra() {
        if let nextIndex = nextAvailablePracticeIndex(after: selectedIndex) {
            selectMudra(nextIndex, animated: false)
            retakePractice()
        } else {
            closeCamera()
        }
    }

    private func nextAvailablePracticeIndex(after index: Int, wrapping: Bool = false) -> Int? {
        // Skip mudras whose practice is still coming soon.
        if let forward = currentFamily.mudras.indices.first(where: { $0 > index && isPracticeAvailable(at: $0) }) {
            return forward
        }
        guard wrapping else { return nil }
        return currentFamily.mudras.indices.first { $0 < index && isPracticeAvailable(at: $0) }
    }

    private func switchPracticeTarget() {
        resetCameraPracticeState()
        if isLiveDetection,
           let detector,
           let targetID = MudraPracticeDetector.taxonomyID(forMudraNamed: currentMudra.name) {
            activeTargetID = targetID
            detector.setTarget(targetID)
        } else {
            startCameraSimulation()
        }
    }

    func finishPractice() {
        closeCamera()
        toasts.show("\(currentMudra.name) done")
    }

    // MARK: - 3D Hand Model Sway

    func updateHandSway(time: Double) {
        if CACurrentMediaTime() - lastHandInteraction > 2.2 {
            let targetYaw = sin(time * 0.9) * 38.0
            handYaw += (targetYaw - handYaw) * 0.05
            handPitch += (0 - handPitch) * 0.05
        }
    }

    func onHandDrag(translation: CGSize) {
        lastHandInteraction = CACurrentMediaTime()
        handYaw += translation.width * 0.7
        handPitch = max(-45, min(45, handPitch - translation.height * 0.4))
    }

    func resetHandRotation() {
        handYaw = 0
        handPitch = 0
        lastHandInteraction = CACurrentMediaTime()
    }

    // MARK: - Globe Math

    static func rotateTo(_ m: Mat3, target: Vec3) -> Mat3 {
        let q = apply(m, p: target)
        let ax = (q.y, -q.x, 0.0)
        let s = hypot(ax.0, ax.1)
        let ang = atan2(s, q.z)
        if s < 1e-6 { return m }
        return mul(rotAxis(x: ax.0 / s, y: ax.1 / s, z: 0, angle: ang), m)
    }

    func rotateGlobeTo(_ target: Vec3, animated: Bool) {
        let currentM = rotationMatrices[familyIndex]
        let q = Self.apply(currentM, p: target)
        let ax = (q.y, -q.x)
        let s = hypot(ax.0, ax.1)
        let ang = atan2(s, q.z)
        if s < 1e-5 || ang < 0.002 { return }

        if animated {
            globeTween = GlobeTween(
                r0: currentM,
                axis: (ax.0 / s, ax.1 / s),
                angle: ang,
                start: CACurrentMediaTime(),
                duration: 0.52
            )
            startGlobeTicker()
        } else {
            rotationMatrices[familyIndex] = Self.mul(Self.rotAxis(x: ax.0 / s, y: ax.1 / s, z: 0, angle: ang), currentM)
        }
    }

    private func startGlobeTicker() {
        if globeTicker == nil {
            globeTicker = FrameTicker { [weak self] _, now in
                self?.tickGlobe(now)
            }
        }
        globeTicker?.start()
    }

    private func tickGlobe(_ now: Double) {
        guard let t = globeTween else {
            globeTicker?.stop()
            return
        }
        let u = min(1.0, (now - t.start) / t.duration)
        let e = 1.0 - pow(1.0 - u, 3.0)
        let rot = Self.rotAxis(x: t.axis.0, y: t.axis.1, z: 0, angle: t.angle * e)
        rotationMatrices[familyIndex] = Self.mul(rot, t.r0)

        if u >= 1.0 {
            globeTween = nil
            globeTicker?.stop()
        }
    }

    static func apply(_ m: Mat3, p: Vec3) -> Vec3 {
        Vec3(
            x: m.0.0 * p.x + m.0.1 * p.y + m.0.2 * p.z,
            y: m.1.0 * p.x + m.1.1 * p.y + m.1.2 * p.z,
            z: m.2.0 * p.x + m.2.1 * p.y + m.2.2 * p.z
        )
    }

    static func mul(_ a: Mat3, _ b: Mat3) -> Mat3 {
        (
            (a.0.0 * b.0.0 + a.0.1 * b.1.0 + a.0.2 * b.2.0, a.0.0 * b.0.1 + a.0.1 * b.1.1 + a.0.2 * b.2.1, a.0.0 * b.0.2 + a.0.1 * b.1.2 + a.0.2 * b.2.2),
            (a.1.0 * b.0.0 + a.1.1 * b.1.0 + a.1.2 * b.2.0, a.1.0 * b.0.1 + a.1.1 * b.1.1 + a.1.2 * b.2.1, a.1.0 * b.0.2 + a.1.1 * b.1.2 + a.1.2 * b.2.2),
            (a.2.0 * b.0.0 + a.2.1 * b.1.0 + a.2.2 * b.2.0, a.2.0 * b.0.1 + a.2.1 * b.1.1 + a.2.2 * b.2.1, a.2.0 * b.0.2 + a.2.1 * b.1.2 + a.2.2 * b.2.2)
        )
    }

    static func rotAxis(x: Double, y: Double, z: Double, angle: Double) -> Mat3 {
        let c = cos(angle), s = sin(angle), t = 1.0 - c
        return (
            (t * x * x + c,     t * x * y - s * z, t * x * z + s * y),
            (t * x * y + s * z, t * y * y + c,     t * y * z - s * x),
            (t * x * z - s * y, t * y * z + s * x, t * z * z + c)
        )
    }

    struct GlobeTween {
        var r0: Mat3
        var axis: (Double, Double)
        var angle: Double
        var start: Double
        var duration: Double
    }
}

