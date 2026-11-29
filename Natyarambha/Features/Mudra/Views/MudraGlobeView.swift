//
//  MudraGlobeView.swift
//  Natyarambha
//

import SwiftUI

struct MudraGlobeView: View {
    @Environment(\.palette) private var palette
    @Bindable var viewModel: MudraFlowViewModel

    @State private var dragStartRotation: MudraFlowViewModel.Mat3?
    @State private var dragLastPoint: CGPoint = .zero

    var body: some View {
        let isLearn = viewModel.isLearn
        let family = viewModel.currentFamily
        let mudras = family.mudras
        let selectedIndex = viewModel.selectedIndex
        let currentMudra = viewModel.currentMudra

        ZStack(alignment: .top) {
            palette.bg
                .overlay {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [palette.c1.opacity(0.45), .clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 210
                            )
                        )
                        .frame(width: 420, height: 420)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    GlassIconButton(icon: .back, accessibilityLabel: "Back to Mudras") {
                        viewModel.back()
                    }
                    Spacer()
                    GlassIconButton(icon: .list, accessibilityLabel: "Show all mudras as a list") {
                        viewModel.showMudraList()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .zIndex(6)

                // Header titles
                VStack(alignment: .leading, spacing: 0) {
                    EyebrowText(text: isLearn ? "Mudras" : "Practice", color: palette.acc)
                    Text(family.key)
                        .cssFont(44, .light, tracking: -0.02)
                        .foregroundStyle(.white)
                        .padding(.top, 2)
                    Text(family.subtitle)
                        .font(.system(size: 17))
                        .foregroundStyle(palette.tx2)
                        .cssLineHeight(1.35, fontSize: 17)
                        .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 10)

                // Search bar + Globe stacked cleanly so search dropdown floats over globe
                ZStack(alignment: .top) {
                    // 3D Globe Canvas & Interactive Layer
                    globeArea(family: family, selectedIndex: selectedIndex)
                        .padding(.top, 46)

                    // Search bar on top
                    searchBar
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .zIndex(7)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Bottom Mudra Card + Pagination
                VStack(spacing: 12) {
                    mudraBottomCard(mudra: currentMudra, totalCount: mudras.count, isLearn: isLearn)
                        .padding(.horizontal, 16)

                    paginationDots(count: mudras.count, selected: selectedIndex)
                }
                .padding(.bottom, 16)
                .zIndex(5)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 8) {
                    AppIcon(kind: .search, size: 18, color: palette.tx2)
                    TextField("Search mudras", text: $viewModel.searchQuery)
                        .font(.system(size: 17))
                        .foregroundStyle(.white)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onTapGesture {
                            viewModel.isSearchFocused = true
                        }

                    if !viewModel.searchQuery.isEmpty {
                        Button {
                            viewModel.searchQuery = ""
                        } label: {
                            AppIcon(kind: .clearField, size: 18, color: palette.tx2)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .frame(height: 40)
                .background(GlassBackground(shape: RoundedRectangle(cornerRadius: 12)))

                if viewModel.isSearchFocused || !viewModel.searchQuery.isEmpty {
                    Button("Cancel") {
                        viewModel.searchQuery = ""
                        viewModel.isSearchFocused = false
                        hideKeyboard()
                    }
                    .font(.system(size: 17))
                    .foregroundStyle(palette.acc)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }

            // Dropdown results
            if !viewModel.searchQuery.isEmpty {
                let hits = viewModel.searchHits
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        if hits.isEmpty {
                            Text("No mudras match “\(viewModel.searchQuery)”")
                                .font(.system(size: 15))
                                .foregroundStyle(palette.tx2)
                                .padding(.vertical, 24)
                                .frame(maxWidth: .infinity)
                        } else {
                            ForEach(hits, id: \.0) { item in
                                let (i, mudra) = item
                                Button {
                                    viewModel.selectMudra(i)
                                    viewModel.searchQuery = ""
                                    viewModel.isSearchFocused = false
                                    hideKeyboard()
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(palette.c1)
                                                .frame(width: 36, height: 36)
                                            HandGlyphView(
                                                code: mudra.code,
                                                pair: viewModel.currentFamily.isDoubleHand,
                                                color: palette.acc,
                                                lineWidth: 2.0,
                                                height: 26
                                            )
                                        }
                                        Text(mudra.name)
                                            .font(.system(size: 17))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text("\(i + 1)")
                                            .font(.system(size: 13))
                                            .foregroundStyle(palette.tx2)
                                    }
                                    .padding(.horizontal, 16)
                                    .frame(height: 56)
                                }
                                .buttonStyle(RowPressStyle())

                                if i != hits.last?.0 {
                                    Divider().background(Color.white.opacity(0.1))
                                }
                            }
                        }
                    }
                }
                .frame(maxHeight: 280)
                .background(palette.card)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(palette.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.55), radius: 20, y: 18)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.isSearchFocused)
        .animation(.easeInOut(duration: 0.2), value: viewModel.searchQuery.isEmpty)
    }

    // MARK: - Globe Area

    private func globeArea(family: MudraFamily, selectedIndex: Int) -> some View {
        GeometryReader { geo in
            let globeCenter = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 + 4)
            let sphereRadius: CGFloat = min(162, max(96, min(geo.size.width * 0.40, geo.size.height * 0.42)))
            let currentM = viewModel.rotationMatrices[viewModel.familyIndex]
            let positions = viewModel.globePositions[viewModel.familyIndex]
            let projected = computeProjectedBells(
                matrix: currentM,
                positions: positions,
                count: family.mudras.count,
                center: globeCenter,
                radius: sphereRadius
            )

            ZStack {
                // Globe sphere canvas (curves and bells)
                Canvas { ctx, _ in
                    drawGlobe(
                        ctx: ctx,
                        matrix: currentM,
                        projected: projected,
                        family: family,
                        center: globeCenter,
                        radius: sphereRadius
                    )
                }

                // Selected bell glowing ring & name pill
                if let selected = projected.first(where: { $0.index == selectedIndex }), selected.z > -0.15 {
                    let ringY = selected.y
                    let flipBelow = ringY - selected.size * 0.85 - 32 < 12
                    let pillY = flipBelow
                        ? min(geo.size.height - 20, ringY + selected.size * 0.72 + 16)
                        : max(20, ringY - selected.size * 0.85 - 12)
                    let clampedPillX = min(max(selected.x, 86), max(86, geo.size.width - 86))

                    // Ring
                    Circle()
                        .stroke(palette.acc, lineWidth: 1.5)
                        .shadow(color: palette.acc.opacity(0.6), radius: 13)
                        .overlay(Circle().stroke(palette.acc.opacity(0.3), lineWidth: 18).blur(radius: 8))
                        .frame(width: 80, height: 80)
                        .scaleEffect(selected.size * 1.3 / 80)
                        .position(x: selected.x, y: ringY)
                        .allowsHitTesting(false)

                    // Pill floating above (or below if near the search bar)
                    Text(family.mudras[selectedIndex].name + (viewModel.isLearn ? "" : (viewModel.isPracticeAvailable ? " · tap to practice" : " · coming soon")))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(Color(r: 36, g: 36, b: 38, a: 0.92))
                                .overlay(RoundedRectangle(cornerRadius: 18).stroke(palette.line, lineWidth: 1))
                        )
                        .fixedSize()
                        .position(x: clampedPillX, y: pillY)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        onGlobeDragChanged(value: value, sphereRadius: sphereRadius)
                    }
                    .onEnded { value in
                        onGlobeDragEnded(value: value, projected: projected)
                    }
            )
        }
    }

    private struct ProjectedBell {
        let index: Int
        /// Centre of the bell body (hit testing, highlight ring, pill).
        let x: CGFloat
        let y: CGFloat
        let z: Double
        let size: CGFloat
        let scale: CGFloat
        /// Where the bell's loop is tied onto the rope.
        let anchor: CGPoint
        /// Rope thickness at the anchor, for the knot.
        let ropeThickness: CGFloat
    }

    /// The bell image (300 × 355) has its hanging loop near the top edge; this
    /// fraction of the height sits above the rope so the loop wraps it.
    private static let loopAboveRope: CGFloat = 0.05

    private func computeProjectedBells(
        matrix: MudraFlowViewModel.Mat3,
        positions: [MudraFlowViewModel.Vec3],
        count: Int,
        center: CGPoint,
        radius: CGFloat
    ) -> [ProjectedBell] {
        let d = 3.4
        return (0..<count).map { i in
            let q = MudraFlowViewModel.apply(matrix, p: positions[i])
            let pf = d / (d - q.z)
            let anchor = CGPoint(
                x: center.x + CGFloat(q.x) * radius * CGFloat(pf),
                y: center.y - CGFloat(q.y) * radius * CGFloat(pf)
            )
            let size = 40.0 * CGFloat(pf) * CGFloat(0.58 + 0.42 * (q.z + 1.0) / 2.0)
            // Hang straight down from the rope, whatever way the globe is turned.
            let h = size * 1.183
            let centreY = anchor.y + h * (0.5 - Self.loopAboveRope)
            return ProjectedBell(
                index: i, x: anchor.x, y: centreY, z: q.z, size: size, scale: CGFloat(pf),
                anchor: anchor, ropeThickness: Self.ropeThickness(radius: radius) * CGFloat(pf)
            )
        }
    }

    private func drawGlobe(
        ctx: GraphicsContext,
        matrix: MudraFlowViewModel.Mat3,
        projected: [ProjectedBell],
        family: MudraFamily,
        center: CGPoint,
        radius: CGFloat
    ) {
        // Braided rope rings (the Home rope's texture). The far half of each
        // ring is drawn first so near bells and ropes sit on top of it.
        let runs = ropeRuns(matrix: matrix, center: center, radius: radius)

        ctx.withCGContext { cg in
            for run in runs where !run.isFront {
                RopeTexture.shared.draw(along: run.points, thickness: run.thickness, alpha: run.alpha, in: cg)
            }
        }

        // Draw bells sorted by depth z
        let sorted = projected.sorted { $0.z < $1.z }
        drawBells(sorted.filter { $0.z < 0 }, ctx: ctx, family: family)

        ctx.withCGContext { cg in
            for run in runs where run.isFront {
                RopeTexture.shared.draw(along: run.points, thickness: run.thickness, alpha: run.alpha, in: cg)
            }
        }

        drawBells(sorted.filter { $0.z >= 0 }, ctx: ctx, family: family)
    }

    private func drawBells(_ bells: [ProjectedBell], ctx: GraphicsContext, family: MudraFamily) {
        for bell in bells {
            let mudra = family.mudras[bell.index]
            let isLearned = viewModel.isMudraCompletedOrPracticed(family: viewModel.familyIndex, index: bell.index)
            let alpha = bell.z < 0 ? (0.22 + 0.6 * (bell.z + 1)) : 1.0

            let w = bell.size
            let h = w * 1.183
            let rect = CGRect(x: bell.x - w / 2, y: bell.y - h / 2, width: w, height: h)

            var bellCtx = ctx
            bellCtx.opacity = alpha

            // Bell base image, then the rope binding over its loop
            if let bellUi = AppAssets.bellUIImage {
                bellCtx.draw(Image(uiImage: bellUi), in: rect)
            }
            drawKnot(at: bell.anchor, thickness: bell.ropeThickness, ctx: bellCtx)

            // Medallion glyph overlay
            if bell.z > -0.2 {
                let cx = bell.x
                let cy = bell.y + h * 0.06
                let r = w * 0.3

                // Medallion background
                let medalRect = CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
                bellCtx.fill(
                    Path(ellipseIn: medalRect),
                    with: .color(palette.c1)
                )

                if let thumb = MudraAssets.thumbnail(for: mudra.name) {
                    var thumbCtx = bellCtx
                    thumbCtx.clip(to: Path(ellipseIn: medalRect.insetBy(dx: 1, dy: 1)))
                    let thumbSize = r * 1.9
                    let thumbRect = CGRect(
                        x: cx - thumbSize * 0.5,
                        y: cy - thumbSize * 0.5,
                        width: thumbSize,
                        height: thumbSize
                    )
                    thumbCtx.draw(Image(uiImage: thumb), in: thumbRect)
                } else {
                    // Hand glyph fallback for mudras without 3D thumbnails
                    let glyphPath = family.isDoubleHand
                        ? HandGeometry.pair(mudra.code)
                        : HandGeometry.hand(mudra.code)
                    let glyphScale = (r * 1.3) / 130.0
                    var transformed = glyphPath.applying(CGAffineTransform(scaleX: glyphScale, y: glyphScale))
                    let bounds = transformed.boundingRect
                    transformed = transformed.applying(CGAffineTransform(
                        translationX: cx - bounds.midX,
                        y: cy - bounds.midY
                    ))
                    bellCtx.stroke(transformed, with: .color(palette.acc), lineWidth: 1.5)
                }

                bellCtx.stroke(
                    Path(ellipseIn: medalRect),
                    with: .color(palette.acc),
                    lineWidth: 1.5
                )

                // Completion ring + badge + checkmark
                if isLearned {
                    let ringRect = CGRect(
                        x: bell.x - w * 0.55,
                        y: bell.y + h * 0.02 - h * 0.52,
                        width: w * 1.1,
                        height: h * 1.04
                    )
                    bellCtx.stroke(Path(ellipseIn: ringRect), with: .color(palette.acc), lineWidth: 2.0)

                    let badgeR = w * 0.17
                    let bx = cx + w * 0.28
                    let by = cy + h * 0.25
                    let badgeRect = CGRect(x: bx, y: by, width: badgeR * 2, height: badgeR * 2)
                    bellCtx.fill(Path(ellipseIn: badgeRect), with: .color(palette.acc))
                    bellCtx.stroke(Path(ellipseIn: badgeRect), with: .color(palette.card), lineWidth: 1.5)

                    var check = Path()
                    let cMidX = bx + badgeR
                    let cMidY = by + badgeR
                    check.move(to: CGPoint(x: cMidX - badgeR * 0.42, y: cMidY + badgeR * 0.04))
                    check.addLine(to: CGPoint(x: cMidX - badgeR * 0.1, y: cMidY + badgeR * 0.36))
                    check.addLine(to: CGPoint(x: cMidX + badgeR * 0.44, y: cMidY - badgeR * 0.32))
                    bellCtx.stroke(
                        check,
                        with: .color(palette.on),
                        style: StrokeStyle(lineWidth: max(1.2, badgeR * 0.26), lineCap: .round, lineJoin: .round)
                    )
                }
            }
        }
    }

    /// Rope thickness on the globe's front face.
    private static func ropeThickness(radius: CGFloat) -> CGFloat { max(3.5, radius * 0.058) }

    /// A small binding of rope where a bell's loop is tied on.
    private func drawKnot(at p: CGPoint, thickness t: CGFloat, ctx: GraphicsContext) {
        let rect = CGRect(x: p.x - t * 0.85, y: p.y - t * 0.7, width: t * 1.7, height: t * 1.4)
        let knot = Path(roundedRect: rect, cornerRadius: t * 0.6)
        ctx.fill(knot, with: .linearGradient(
            Gradient(colors: [Color(hex: 0xC8392C), Color(hex: 0x7A1610)]),
            startPoint: CGPoint(x: rect.midX, y: rect.minY),
            endPoint: CGPoint(x: rect.midX, y: rect.maxY)
        ))
        // Two wraps of the binding.
        for k in [0.36, 0.64] {
            var wrap = Path()
            let x = rect.minX + rect.width * k
            wrap.move(to: CGPoint(x: x - t * 0.18, y: rect.minY + 0.5))
            wrap.addLine(to: CGPoint(x: x + t * 0.18, y: rect.maxY - 0.5))
            ctx.stroke(wrap, with: .color(.black.opacity(0.35)), lineWidth: max(0.6, t * 0.14))
        }
        ctx.stroke(knot, with: .color(.black.opacity(0.4)), lineWidth: 0.6)
    }

    /// A stretch of one ring that stays on the near or far side of the globe.
    private struct RopeRun {
        var points: [CGPoint] = []
        var thickness: [CGFloat] = []
        var alpha: [CGFloat] = []
        var isFront: Bool
    }

    /// Four meridians and five parallels, as closed loops on the unit sphere.
    private static let globeRings: [[MudraFlowViewModel.Vec3]] = {
        let steps = 48
        var rings: [[MudraFlowViewModel.Vec3]] = []
        for k in 0..<4 {
            let a = Double(k) * .pi / 4.0
            rings.append((0...steps).map { j in
                let t = Double(j) / Double(steps) * 2 * .pi
                return MudraFlowViewModel.Vec3(x: cos(t) * cos(a), y: sin(t), z: cos(t) * sin(a))
            })
        }
        for deg in MudraFlowViewModel.ropeLatitudes {
            let lat = deg * .pi / 180.0
            rings.append((0...steps).map { j in
                let t = Double(j) / Double(steps) * 2 * .pi
                return MudraFlowViewModel.Vec3(x: cos(lat) * cos(t), y: sin(lat), z: cos(lat) * sin(t))
            })
        }
        return rings
    }()

    /// Projects every ring and splits it where it crosses from the far side to
    /// the near side, so the two halves can be layered around the bells.
    private func ropeRuns(matrix: MudraFlowViewModel.Mat3, center: CGPoint, radius: CGFloat) -> [RopeRun] {
        let baseThickness = Self.ropeThickness(radius: radius)
        var runs: [RopeRun] = []
        for ring in Self.globeRings {
            var current: RopeRun?
            for p in ring {
                let q = MudraFlowViewModel.apply(matrix, p: p)
                let pf = 3.4 / (3.4 - q.z)
                let point = CGPoint(
                    x: center.x + CGFloat(q.x) * radius * CGFloat(pf),
                    y: center.y - CGFloat(q.y) * radius * CGFloat(pf)
                )
                let front = q.z >= 0
                let thickness = baseThickness * CGFloat(pf)
                let alpha = front ? 1 : CGFloat(0.28 + 0.5 * (q.z + 1) / 2)

                if current?.isFront != front {
                    // Share the crossing vertex so the rope has no gap.
                    if var run = current {
                        run.points.append(point)
                        run.thickness.append(thickness)
                        run.alpha.append(alpha)
                        runs.append(run)
                    }
                    current = RopeRun(isFront: front)
                }
                current?.points.append(point)
                current?.thickness.append(thickness)
                current?.alpha.append(alpha)
            }
            if let run = current { runs.append(run) }
        }
        return runs
    }

    // MARK: - Drag Gesture

    private func onGlobeDragChanged(value: DragGesture.Value, sphereRadius: CGFloat) {
        if dragStartRotation == nil {
            dragStartRotation = viewModel.rotationMatrices[viewModel.familyIndex]
            dragLastPoint = value.startLocation
        }
        let dx = value.location.x - dragLastPoint.x
        let dy = value.location.y - dragLastPoint.y
        dragLastPoint = value.location

        let w = (Double(dy) / Double(sphereRadius), Double(dx) / Double(sphereRadius))
        let len = hypot(w.0, w.1)
        if len > 0 {
            let rot = MudraFlowViewModel.rotAxis(x: w.0 / len, y: w.1 / len, z: 0, angle: len)
            viewModel.rotationMatrices[viewModel.familyIndex] = MudraFlowViewModel.mul(rot, viewModel.rotationMatrices[viewModel.familyIndex])
        }
    }

    private func onGlobeDragEnded(value: DragGesture.Value, projected: [ProjectedBell]) {
        dragStartRotation = nil
        let dist = hypot(value.translation.width, value.translation.height)
        if dist < 6 {
            let tapPt = value.location
            if let hit = projected.filter({ $0.z > -0.3 }).min(by: {
                hypot($0.x - tapPt.x, $0.y - tapPt.y) < hypot($1.x - tapPt.x, $1.y - tapPt.y)
            }), hypot(hit.x - tapPt.x, hit.y - tapPt.y) < hit.size * 0.8 {
                if hit.index == viewModel.selectedIndex {
                    viewModel.openSelectedMudra()
                } else {
                    viewModel.selectMudra(hit.index)
                }
                return
            }
        }

        // Snap to nearest bell
        if let best = projected.max(by: { $0.z < $1.z }) {
            viewModel.selectMudra(best.index)
        }
    }

    // MARK: - Bottom Mudra Card

    private func mudraBottomCard(mudra: Mudra, totalCount: Int, isLearn: Bool) -> some View {
        HStack(spacing: 12) {
            // Tappable main content area
            HStack(spacing: 12) {
                // Large thumbnail circle
                ZStack {
                    Circle()
                        .fill(Color.clear)
                        .overlay(
                            OrbFill(
                                center: UnitPoint(x: 0.36, y: 0.26),
                                end: 0.85,
                                extent: .closestSide,
                                bronzeInPractice: true
                            )
                        )
                        .clipShape(Circle())
                        .overlay(Circle().stroke(palette.acc, lineWidth: 1.5))
                        .shadow(color: palette.c1.opacity(0.55), radius: 11)
                        .frame(width: 72, height: 72)

                    HandGlyphView(
                        code: mudra.code,
                        pair: viewModel.currentFamily.isDoubleHand,
                        color: palette.acc,
                        lineWidth: 2.4,
                        height: 54
                    )
                }

                // Text
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(mudra.name)
                            .cssFont(22, .semibold, tracking: -0.01)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("\(viewModel.selectedIndex + 1) / \(totalCount)")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(palette.tx2)
                    }

                    Text(mudra.meaning)
                        .font(.system(size: 13))
                        .foregroundStyle(palette.tx2)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(isLearn ? "TAP TO OPEN" : (viewModel.isPracticeAvailable ? "TAP TO PRACTICE" : "PRACTICE COMING SOON"))
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.4)
                        .foregroundStyle(palette.acc)
                }

                Spacer(minLength: 4)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.openSelectedMudra()
            }

            // Arrows
            HStack(spacing: 6) {
                Button {
                    viewModel.selectPreviousMudra()
                } label: {
                    AppIcon(kind: .back, size: 20, color: .white)
                        .frame(width: 40, height: 40)
                        .background(GlassBackground(shape: Circle()))
                }
                .buttonStyle(PressScaleStyle())
                .disabled(viewModel.selectedIndex == 0)
                .opacity(viewModel.selectedIndex == 0 ? 0.3 : 1)

                Button {
                    viewModel.selectNextMudra()
                } label: {
                    AppIcon(kind: .forward, size: 20, color: .white)
                        .frame(width: 40, height: 40)
                        .background(GlassBackground(shape: Circle()))
                }
                .buttonStyle(PressScaleStyle())
                .disabled(viewModel.selectedIndex == totalCount - 1)
                .opacity(viewModel.selectedIndex == totalCount - 1 ? 0.3 : 1)
            }
        }
        .padding(14)
        .background(palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 32))
        .overlay(RoundedRectangle(cornerRadius: 32).stroke(palette.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 20, y: 14)
        .simultaneousGesture(
            DragGesture(minimumDistance: 20)
                .onEnded { v in
                    if v.translation.width > 40 {
                        viewModel.selectPreviousMudra()
                    } else if v.translation.width < -40 {
                        viewModel.selectNextMudra()
                    }
                }
        )
    }

    // MARK: - Dots

    private func paginationDots(count: Int, selected: Int) -> some View {
        let totalPages = Int(ceil(Double(count) / 4.0))
        let currentPage = selected / 4

        return HStack(spacing: 7) {
            ForEach(0..<totalPages, id: \.self) { p in
                Capsule()
                    .fill(p == currentPage ? palette.acc : Color.white.opacity(0.28))
                    .frame(width: p == currentPage ? 22 : 7, height: 7)
                    .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.3), value: currentPage)
            }
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

#Preview {
    let coordinator = AppCoordinator()
    let viewModel = MudraFlowViewModel(
        families: DefaultMudraRepository().familiesSync(),
        navigator: coordinator,
        progress: ProgressStore(),
        toasts: ToastCenter(),
        sheets: SheetCenter(),
        sound: AudioService(),
        haptics: HapticService()
    )
    MudraGlobeView(viewModel: viewModel)
        .environment(ToastCenter())
        .environment(SheetCenter())
        .preferredColorScheme(.dark)
}
