import OddlingsCore
import SwiftUI
import UIKit

/// Regionskarte (R-2, 07 „Kampagnenkarte"). Die gemalte Karte deckt den ganzen
/// Schirm bis an jeden Rand (D-472); rechts liegt die Missionstafel des gewählten
/// Knotens darüber. Die Karte gleitet so weit, dass der gewählte Knoten links frei
/// steht, und lässt sich mit dem Finger ziehen. Die Ansicht liest nur den `AppFlow`;
/// was offen ist, entscheidet die Region im Kern, wo das Bild liegt, `RegionCamera`.
struct CampaignMapView: View {
    let flow: AppFlow
    /// Ankunft aus der Weltkarte (W-1, Konzept 3.3): Die Karte tritt aus der
    /// weißen Wolke, die Knoten fallen nacheinander herein. Beim ersten Bild
    /// gesetzt, damit kein Bild ohne Wolke dazwischen aufblitzt.
    @State private var arrivalWhite: Double
    @State private var nodesLanded: Bool
    /// Nachfedern (W-2, D-575): Die Fahrt landet etwas zu nah, die Karte federt zurück.
    @State private var arrivalScale: CGFloat
    /// Tafel und Kopfleiste gleiten nach dem Schnitt herein, statt aufzutauchen.
    @State private var chromeShown: Bool
    /// Linke obere Ecke des Kartenbilds; nil, bis die Karte ihre Größe kennt: dann
    /// steht sie wie am Ende der Fahrt aus der Welt (Match-Cut, D-345).
    @State private var origin: CGPoint?
    /// Laufendes Ziehen mit dem Finger, auf `origin` gerechnet.
    @State private var drag: CGSize = .zero

    init(flow: AppFlow) {
        self.flow = flow
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        // Schleier statt Weiß (D-573): Die Welt hat die Karte schon gezeigt; nur bei
        // „Bewegung reduzieren“ geht der Wechsel weiter durch Weiß.
        _arrivalWhite = State(initialValue: flow.mapArrival ? (reduceMotion ? 1 : WorldStyle.hazePeak) : 0)
        _nodesLanded = State(initialValue: !flow.mapArrival)
        _arrivalScale = State(initialValue: flow.mapArrival && !reduceMotion ? WorldStyle.arrivalOvershoot : 1)
        _chromeShown = State(initialValue: !flow.mapArrival)
    }

    var body: some View {
        GeometryReader { proxy in
            let camera = Self.camera(size: proxy.size, leading: proxy.safeAreaInsets.leading,
                                     trailing: proxy.safeAreaInsets.trailing)
            let base = origin ?? Self.arrival(camera, flow: flow)
            let rect = camera.rect(origin: CGPoint(x: base.x + drag.width, y: base.y + drag.height))
            ZStack(alignment: .topLeading) {
                CampaignStyle.forestDeep
                ZStack(alignment: .topLeading) {
                    MapBackdrop(campaign: flow.campaign, rect: rect)
                    ForEach(Array(flow.campaign.nodes.enumerated()), id: \.element.id) { index, node in
                        NodeButton(
                            node: node,
                            state: flow.state(of: node),
                            selected: flow.selectedNode == node.id,
                            highlighted: flow.justImproved == node.id
                        ) { flow.selectedNode = node.id }
                        .scaleEffect(nodesLanded ? 1 : 1.6)
                        .opacity(nodesLanded ? 1 : 0)
                        .animation(.spring(response: 0.32, dampingFraction: 0.62)
                            .delay(WorldStyle.arrivalFade * 0.5 + Double(index) * WorldStyle.nodeStagger),
                                   value: nodesLanded)
                        .position(Self.point(node.position, in: rect))
                    }
                }
                .scaleEffect(arrivalScale, anchor: Self.anchor(of: Self.point(flow.arrivalFocus, in: Self.arrivalRect(camera, flow: flow)), in: proxy.size))
                // Das Kartenbild ist größer als der Schirm; ohne feste Größe wüchse der
                // Stapel mit, und die Tafel ragte unten aus dem Bild (TablesE2ETests).
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: CampaignStyle.dragThreshold)
                        .onChanged { value in drag = value.translation }
                        .onEnded { value in
                            origin = camera.clamped(CGPoint(x: base.x + value.translation.width,
                                                            y: base.y + value.translation.height))
                            drag = .zero
                        }
                )
                MapHeader(flow: flow)
                    .padding(.top, CampaignStyle.margin)
                    .padding(.leading, proxy.safeAreaInsets.leading + CampaignStyle.margin)
                    .opacity(chromeShown ? 1 : 0)
                MissionPanel(flow: flow)
                    .frame(width: camera.panel)
                    .shadow(color: .black.opacity(0.4), radius: CampaignStyle.panelShadow, x: -3, y: 0)
                    .offset(x: chromeShown ? 0 : camera.panel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            .onChange(of: flow.selectedNode) { _, id in
                guard let node = flow.campaign.node(id) else { return }
                let next = camera.revealing(node.position, from: base, margin: CampaignStyle.revealMargin)
                withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) { origin = next }
            }
        }
        .ignoresSafeArea()
        .overlay {
            if arrivalWhite > 0 {
                Color.white.opacity(arrivalWhite).ignoresSafeArea().allowsHitTesting(false)
            }
        }
        .onAppear {
            // Für die Fahrt zurück liegt die Welt entpackt bereit (D-571).
            MapImageCache.prepare(WorldStyle.image)
            MapImageCache.prepare(WorldStyle.seaImage)
            guard flow.mapArrival else { return }
            flow.finishMapArrival()
            withAnimation(.easeOut(duration: WorldStyle.arrivalFade)) { arrivalWhite = 0 }
            withAnimation(.spring(duration: WorldStyle.arrivalSettle, bounce: WorldStyle.arrivalBounce)) { arrivalScale = 1 }
            withAnimation(.easeOut(duration: WorldStyle.panelArrival)) { chromeShown = true }
            nodesLanded = true
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map")
    }

    /// Die Kamera der Karte auf einem Schirm; auch die Weltkarte rechnet damit, damit
    /// die Fahrt genau dort landet, wo die Regionskarte das Bild zeichnet.
    static func camera(size: CGSize, leading: CGFloat, trailing: CGFloat) -> RegionCamera {
        RegionCamera(size: size, leading: leading, panel: CampaignStyle.panelWidth + trailing)
    }

    /// Lage beim Öffnen: der gewählte Knoten mittig in der freien Fläche.
    static func arrival(_ camera: RegionCamera, flow: AppFlow) -> CGPoint {
        camera.centered(on: flow.arrivalFocus)
    }

    /// Lage des Kartenbilds beim Öffnen, wie die Fahrt sie anfliegt.
    static func arrivalRect(_ camera: RegionCamera, flow: AppFlow) -> CGRect {
        camera.rect(origin: arrival(camera, flow: flow))
    }

    /// Ein Schirmpunkt als Anker für `scaleEffect`.
    static func anchor(of point: CGPoint, in size: CGSize) -> UnitPoint {
        UnitPoint(x: size.width > 0 ? point.x / size.width : 0.5, y: size.height > 0 ? point.y / size.height : 0.5)
    }

    static func point(_ position: Point, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + position.x * rect.width, y: rect.minY + position.y * rect.height)
    }
}

// MARK: - Hintergrund

/// Gezeichneter Flüsterwald, bis das gemalte Bild im Katalog liegt. Bäume an
/// festen, aus dem Index abgeleiteten Stellen: kein Zufall, damit die Karte bei
/// jedem Öffnen gleich aussieht.
private struct MapBackdrop: View {
    let campaign: CampaignConfig
    let rect: CGRect

    var body: some View {
        ZStack(alignment: .topLeading) {
            // Über den Zwischenspeicher: Die Fahrt hat das Bild schon entpackt (D-571).
            if let map = Image.map(CampaignStyle.mapImage(for: campaign.id)) {
                // Das Bild deckt den ganzen Schirm (D-472); kein weicher Rand und
                // keine unscharfe Füllung mehr wie unter D-213.
                // Links darf die Karte um die sichere Fläche hereinrücken (Dynamic
                // Island); davor setzt sie sich gespiegelt im Schatten fort, ohne Naht.
                if rect.minX > 0 {
                    map
                        .resizable()
                        .frame(width: rect.width, height: rect.height)
                        .scaleEffect(x: -1, y: 1)
                        .overlay(LinearGradient(colors: [Color.black.opacity(CampaignStyle.mirrorShade), .clear],
                                                startPoint: .leading, endPoint: .trailing)
                            .frame(width: rect.width * CampaignStyle.mirrorFade)
                            .frame(maxWidth: .infinity, alignment: .trailing))
                        .offset(x: rect.minX - rect.width, y: rect.minY)
                }
                map
                    .resizable()
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.minX, y: rect.minY)
            } else {
                Canvas { context, _ in drawForest(in: &context) }
            }
            Canvas { context, _ in drawTrails(in: &context) }
        }
        .accessibilityHidden(true)
    }

    private func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
    }

    private func blob(_ center: CGPoint, _ radius: CGFloat, _ color: Color, in context: inout GraphicsContext) {
        let shape = Path(ellipseIn: CGRect(x: center.x - radius * 1.3, y: center.y - radius,
                                           width: radius * 2.6, height: radius * 2))
        context.fill(shape, with: .radialGradient(Gradient(colors: [color, color.opacity(0)]),
                                                  center: center, startRadius: 0, endRadius: radius * 1.3))
    }

    private func drawForest(in context: inout GraphicsContext) {
        let frame = Path(roundedRect: rect, cornerRadius: 18)
        context.fill(frame, with: .linearGradient(Gradient(colors: [CampaignStyle.forest, CampaignStyle.forestDeep]),
                                                  startPoint: at(0.3, 0), endPoint: at(0.7, 1)))
        context.clip(to: frame)
        blob(at(0.67, 0.23), rect.height * 0.30, CampaignStyle.swamp, in: &context)
        blob(at(0.67, 0.69), rect.height * 0.30, CampaignStyle.ruins.opacity(0.8), in: &context)
        blob(at(0.90, 0.46), rect.height * 0.22, Color.black.opacity(0.35), in: &context)
        for node in campaign.nodes {
            blob(at(node.position.x, node.position.y), rect.height * 0.13, CampaignStyle.forestLight, in: &context)
        }
        // Baumkronen als dunkle Tupfen auf einem schiefen Gitter.
        let columns = 22, rows = 12
        for row in 0..<rows {
            for column in 0..<columns {
                let index = row * columns + column
                let jitterX = CGFloat((index * 37) % 11) / 11 - 0.5
                let jitterY = CGFloat((index * 53) % 7) / 7 - 0.5
                let x = (CGFloat(column) + 0.5 + jitterX * 0.8) / CGFloat(columns)
                let y = (CGFloat(row) + 0.5 + jitterY * 0.8) / CGFloat(rows)
                guard !campaign.nodes.contains(where: { abs(CGFloat($0.position.x) - x) < 0.07 && abs(CGFloat($0.position.y) - y) < 0.1 })
                else { continue }
                let radius = rect.height * (0.022 + CGFloat(index % 5) * 0.004)
                let center = at(x, y)
                context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius * 0.8,
                                                    width: radius * 2, height: radius * 1.8)),
                             with: .color(CampaignStyle.forestDeep.opacity(0.55)))
                context.fill(Path(ellipseIn: CGRect(x: center.x - radius * 0.7, y: center.y - radius * 1.1,
                                                    width: radius * 1.4, height: radius * 1.2)),
                             with: .color(CampaignStyle.forestLight.opacity(0.35)))
            }
        }
        // Rand abdunkeln, damit der Blick auf die Lichtungen fällt.
        context.fill(frame, with: .radialGradient(Gradient(colors: [.clear, Color.black.opacity(0.45)]),
                                                  center: at(0.5, 0.5), startRadius: rect.height * 0.45,
                                                  endRadius: rect.width * 0.62))
    }

    private func drawTrails(in context: inout GraphicsContext) {
        for node in campaign.nodes {
            for previousID in node.requires {
                guard let previous = campaign.node(previousID) else { continue }
                let from = at(previous.position.x, previous.position.y)
                let to = at(node.position.x, node.position.y)
                // Leicht geschwungen, damit es nach Pfad aussieht und nicht nach Diagramm.
                let middle = CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)
                let normal = CGPoint(x: -(to.y - from.y) * 0.18, y: (to.x - from.x) * 0.18)
                var path = Path()
                path.move(to: from)
                path.addQuadCurve(to: to, control: CGPoint(x: middle.x + normal.x, y: middle.y + normal.y))
                context.stroke(path, with: .color(Color.black.opacity(0.35)),
                               style: StrokeStyle(lineWidth: CampaignStyle.trailWidth + 3, lineCap: .round))
                context.stroke(path, with: .color(CampaignStyle.trail.opacity(0.75)),
                               style: StrokeStyle(lineWidth: CampaignStyle.trailWidth, lineCap: .round, dash: [9, 7]))
            }
        }
    }
}

// MARK: - Kopf

private struct MapHeader: View {
    let flow: AppFlow

    var body: some View {
        HStack(spacing: 10) {
            Button {
                // Ab dem Tippen: Der Aufbau der Weltkarte gehört zur Fahrt heraus (D-570).
                TransitionProbe.shared.begin("heraus", seconds: WorldStyle.outbound * WorldMapView.slowdown + WorldStyle.flightMeasureTail)
                flow.leaveRegion()
            } label: {
                Label(CampaignTexts.back, systemImage: "chevron.left")
            }
            .buttonStyle(ChunkyButtonStyle(kind: .wood, height: 44, fontSize: 17))
            .accessibilityIdentifier("map.back")
            VStack(alignment: .leading, spacing: 0) {
                Text(CampaignTexts.regionLabel(flow.regionNumber).uppercased())
                    .font(UITheme.bodyHeavy(12))
                    .tracking(1.5)
                    .foregroundStyle(CampaignStyle.gold)
                Text(WorldTexts.name(flow.currentRegion ?? ""))
                    .font(UITheme.display(28))
                    .shadow(color: UITheme.outline, radius: 0, x: 0, y: 3)
                    .accessibilityIdentifier("map.region")
            }
            HStack(spacing: 4) {
                Image(systemName: "star.fill").foregroundStyle(CampaignStyle.gold)
                Text("\(flow.regionStars.earned) / \(flow.regionStars.maximum)")
                    .monospacedDigit()
            }
            .font(UITheme.bodyHeavy(16))
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(Capsule().fill(Color.black.opacity(0.45)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(CampaignTexts.stars(flow.regionStars.earned, of: flow.regionStars.maximum))
            .accessibilityIdentifier("map.stars")
        }
        .foregroundStyle(UITheme.cream)
    }
}

// MARK: - Knoten

private struct NodeButton: View {
    let node: CampaignNode
    let state: CampaignNodeState
    let selected: Bool
    let highlighted: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    private var size: CGFloat {
        switch node.kind {
        case .main: CampaignStyle.mainNode
        case .boss: CampaignStyle.bossNode
        case .side: CampaignStyle.sideNode
        }
    }

    private var fill: Color {
        switch state {
        case .completed: CampaignStyle.gold
        case .open: CampaignStyle.parchment
        case .inPreparation: CampaignStyle.parchment.opacity(0.55)
        case .locked: CampaignStyle.locked
        }
    }

    private var symbol: String? {
        switch state {
        case .locked: "lock.fill"
        case .inPreparation: "hammer.fill"
        case .completed, .open: node.kind == .boss ? "crown.fill" : nil
        }
    }

    private var stars: Int {
        if case .completed(let stars) = state { stars } else { 0 }
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                ZStack {
                    if state == .open {
                        shape.fill(CampaignStyle.gold.opacity(0.35))
                            .frame(width: size * 1.45, height: size * 1.45)
                            .scaleEffect(pulsing ? 1.08 : 0.9)
                            .opacity(pulsing ? 0.3 : 0.9)
                    }
                    if selected {
                        shape.stroke(Color.white, lineWidth: 3)
                            .frame(width: size + 12, height: size + 12)
                    }
                    shape.fill(CampaignStyle.woodDark).frame(width: size, height: size)
                        .shadow(color: .black.opacity(0.5), radius: 0, x: 0, y: 3)
                    shape.fill(fill).frame(width: size - CampaignStyle.ring * 2, height: size - CampaignStyle.ring * 2)
                    if let symbol {
                        Image(systemName: symbol)
                            .font(.system(size: size * 0.36, weight: .black))
                            .foregroundStyle(state == .completed(stars: stars) ? CampaignStyle.ink : CampaignStyle.woodDark.opacity(0.8))
                    } else {
                        Text(CampaignTexts.short(node.id))
                            .font(.system(size: size * CampaignStyle.nodeLabelScale,
                                          weight: .heavy, design: .rounded).monospacedDigit())
                            .tracking(-0.25)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .frame(width: size - CampaignStyle.ring * 2,
                                   height: size - CampaignStyle.ring * 2,
                                   alignment: .center)
                            .foregroundStyle(CampaignStyle.ink)
                    }
                }
                .frame(width: size * 1.45, height: size * 1.45)
                if case .completed = state {
                    StarRow(count: stars, size: CampaignStyle.starSize)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(Color.black.opacity(0.5)))
                        .scaleEffect(highlighted && !reduceMotion && pulsing ? 1.25 : 1)
                }
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(CampaignTexts.name(node.id))
        .accessibilityValue(CampaignTexts.accessibilityValue(state))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("map.node.\(node.id)")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: CampaignStyle.pulse).repeatForever(autoreverses: true)) { pulsing = true }
        }
    }

    private var shape: AnyShape {
        node.kind == .side ? AnyShape(Diamond()) : AnyShape(Circle())
    }
}

private struct Diamond: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

struct StarRow: View {
    let count: Int
    let size: CGFloat

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<StarRating.maximum, id: \.self) { index in
                Image(systemName: "star.fill")
                    .font(.system(size: size, weight: .black))
                    .foregroundStyle(index < count ? CampaignStyle.gold : Color.white.opacity(0.25))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CampaignTexts.stars(count, of: StarRating.maximum))
    }
}

// MARK: - Missionstafel

/// Wahl der Stufe (A-10, D-148): erst nach dem Sieg auf Normal sichtbar, damit
/// niemand vor dem ersten Spielen eine Stufe wählen muss. Die Sterne oben folgen
/// der Wahl.
private struct StagePicker: View {
    let flow: AppFlow
    let selected: MissionStage

    var body: some View {
        HStack(spacing: 8) {
            ForEach(MissionStage.allCases, id: \.self) { stage in
                Button { flow.stage = stage } label: {
                    Text(CampaignTexts.stage(stage)).frame(maxWidth: .infinity)
                }
                .buttonStyle(ChunkyButtonStyle(kind: stage == selected ? .gold : .wood,
                                               height: CampaignStyle.stageHeight, fontSize: 16))
                .accessibilityIdentifier("map.stage.\(stage.rawValue)")
                .accessibilityAddTraits(stage == selected ? .isSelected : [])
            }
        }
    }
}

/// Der Avatar über „Starten" (R-5): wer spielt und was sein Volk tut. Keine
/// Wahl mehr; das Volk ist seit dem Aufbau gesetzt (D-063). Das Abzeichen nennt
/// sich selbst, eine eigene Überschrift kostete eine Zeile, die fehlte (U3).
private struct AvatarSummary: View {
    let avatar: Avatar
    let flow: AppFlow
    var detail = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Button { flow.openAvatar() } label: {
                    AvatarBadge(avatar: avatar, rank: flow.rank, size: 36, news: flow.avatarNews)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("map.avatar")
                // Banner der Nebenmissionen als kleine Wimpel neben dem Helden (D-324).
                ForEach(flow.banners, id: \.self) { banner in
                    BannerPennant(id: banner)
                }
            }
            if detail {
                Text(CampaignTexts.raceDetail(avatar.race))
                    .font(UITheme.body(13))
                    .foregroundStyle(CampaignStyle.parchment)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("map.race.detail")
            }
        }
    }
}

/// Wimpel für ein errungenes Banner. Farbe je Banner, damit zwei nebeneinander
/// unterscheidbar bleiben.
struct BannerPennant: View {
    let id: String

    var body: some View {
        Image(systemName: "flag.fill")
            .font(.system(size: 18, weight: .heavy))
            .foregroundStyle(id == "banner-n2" ? CampaignStyle.parchment : CampaignStyle.gold)
            .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(CampaignTexts.bannerName(id))
            .accessibilityIdentifier("map.banner.\(id)")
    }
}

/// Missionstafel rechts. Auf niedrigen Schirmen fällt zuerst die Zeile zum
/// Volk weg, dann die Neuheit, nie Titel, Stand und „Starten" (U3, D-213):
/// Vorher lief die Tafel über, oben war die Art angeschnitten und die Zeile zum
/// Volk endete mit „…“.
struct MissionPanel: View {
    let flow: AppFlow

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(race: true, novelty: true)
            content(race: false, novelty: true)
            content(race: false, novelty: false)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, CampaignStyle.panelPadding)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            LinearGradient(colors: [UITheme.woodFace, UITheme.wood], startPoint: .top, endPoint: .bottom)
                .overlay(alignment: .leading) { Rectangle().fill(UITheme.outline).frame(width: UITheme.line) }
                .ignoresSafeArea()
        )
        .safeAreaPadding(.trailing)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("map.panel")
    }

    /// Inhalt ohne Rahmen; die Tests messen seine Höhe je Fassung.
    func content(race: Bool, novelty showNovelty: Bool) -> some View {
        let node = flow.campaign.node(flow.selectedNode) ?? flow.campaign.nodes[0]
        let state = flow.state(of: node)
        let veteran = flow.veteranOpen(node.id)
        let stage: MissionStage = veteran ? flow.stage : .normal
        return VStack(alignment: .leading, spacing: CampaignStyle.panelSpacing) {
            HStack(alignment: .center) {
                Text(CampaignTexts.kind(node.kind).uppercased())
                    .font(UITheme.bodyHeavy(12))
                    .tracking(1.5)
                    .foregroundStyle(CampaignStyle.gold)
                    .accessibilityIdentifier("map.panel.kind")
                Spacer(minLength: 6)
                StarRow(count: flow.progress.stars(for: node.id, stage: stage), size: 16)
                    .accessibilityIdentifier("map.panel.stars")
            }
            Text(CampaignTexts.name(node.id))
                .font(UITheme.display(28))
                .foregroundStyle(UITheme.cream)
                .shadow(color: UITheme.outline, radius: 0, x: 0, y: 3)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .accessibilityIdentifier("map.panel.title")
            Text(CampaignTexts.lesson(node.id))
                .font(UITheme.body(14))
                .foregroundStyle(CampaignStyle.parchment)
                .fixedSize(horizontal: false, vertical: true)
            if let rule = CampaignTexts.rule(flow.mission(for: node.id)?.mission.specialRule) {
                // Die Sonderregel fällt nie weg: Ohne sie verliert man N1/N2 ohne zu wissen, warum.
                Label(rule, systemImage: "exclamationmark.shield.fill")
                    .font(UITheme.bodyHeavy(14))
                    .foregroundStyle(CampaignStyle.gold)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(rule)
                    .accessibilityIdentifier("map.panel.rule")
            } else if showNovelty, let novelty = CampaignTexts.novelty(node.novelty) {
                Label(novelty, systemImage: "sparkles")
                    .font(UITheme.bodyHeavy(14))
                    .foregroundStyle(CampaignStyle.gold)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let banner = node.banner {
                let line = CampaignTexts.bannerLine(banner, owned: flow.banners.contains(banner))
                Label(line, systemImage: "flag.fill")
                    .font(UITheme.body(14))
                    .foregroundStyle(CampaignStyle.parchment)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(line)
                    .accessibilityIdentifier("map.panel.banner")
            }
            Spacer(minLength: 2)
            if let avatar = flow.avatar { AvatarSummary(avatar: avatar, flow: flow, detail: race) }
            Text(CampaignTexts.status(state, totalStars: flow.progress.unlockStars))
                .font(UITheme.body(14))
                .foregroundStyle(state.isPlayable ? CampaignStyle.parchment : Color.white.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("map.panel.status")
            if veteran { StagePicker(flow: flow, selected: stage) }
            Button { flow.start(node.id, stage: stage) } label: {
                Label(state == .open || !state.isPlayable ? CampaignTexts.start : CampaignTexts.again,
                      systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButtonStyle(kind: .gold, height: CampaignStyle.startHeight, fontSize: 24))
            .disabled(!state.isPlayable)
            .accessibilityIdentifier("map.start")
        }
    }
}
