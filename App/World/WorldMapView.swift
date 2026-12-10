import OddlingsCore
import SwiftUI

/// Weltkarte (W-1, Konzept region-2-und-weltkarte.md, Abschnitt 3). Ein gemalter
/// Kontinent; offene Regionen tippt man an und fliegt durch die Wolken in ihre
/// Regionskarte. Gesperrte liegen grau unter einer Wolkenbank, die nach dem
/// Bosssieg aufreißt. Was offen ist, entscheidet die Welt im Kern; die Ansicht
/// rechnet nur Bilder.
struct WorldMapView: View {
    let flow: AppFlow

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Die laufende Fahrt. Solange sie läuft, nimmt die Karte keine Wahl an;
    /// ein Tippen überspringt sie.
    @State private var flight: Flight?
    /// Region, über der gerade die Wolken aufreißen.
    @State private var revealing: String?
    @State private var revealStart = Date.distantPast
    /// Gesperrte oder kommende Region, deren Tafel offen ist.
    @State private var info: String?
    /// Kurzes Beben der Wolke beim Antippen einer gesperrten Region.
    @State private var shaken: String?

    struct Flight: Equatable {
        var region: String
        var inbound: Bool
        var start: Date
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let image = WorldFlight.imageRect(in: size, aspect: WorldStyle.aspect)
            TimelineView(.animation) { context in
                let frame = flightFrame(at: context.date)
                let camera = camera(for: frame, size: size, safeArea: proxy.safeAreaInsets, image: image)
                let reveal = revealState(at: context.date)
                ZStack(alignment: .topLeading) {
                    WorldStyle.sea
                    let arc = reduceMotion ? 0 : WorldFlight.arc(frame.zoom)
                    worldLayer(image: image, reveal: reveal, time: context.date.timeIntervalSinceReferenceDate,
                               rim: flight.map { $0.region } ?? "", rimStrength: 1 - frame.zoom,
                               detail: flight.map { ($0.region, frame.detail) })
                        .scaleEffect(camera.scale, anchor: .topLeading)
                        .offset(camera.offset)
                        // Bogen und Neigung (D-574): am Ziel null, damit der Schnitt ein Match-Cut bleibt.
                        .offset(y: size.height * WorldStyle.arcLift * arc)
                        .rotationEffect(.degrees(WorldStyle.tiltDegrees * Double(arc)))
                    if flight != nil {
                        flightClouds(frame.clouds, size: size)
                        Color.white.opacity(Double(frame.white) * (reduceMotion ? 1 : WorldStyle.hazePeak))
                            .allowsHitTesting(false)
                    }
                    if reveal.title > 0, let revealing {
                        revealTitle(revealing)
                            .opacity(Double(reveal.title))
                            .frame(width: size.width)
                            .padding(.top, size.height * 0.08)
                    }
                }
                .frame(width: size.width, height: size.height)
            }
            // Das Bild reicht bis an jeden Rand (D-470); Bedienung bleibt in der
            // sicheren Fläche, weg von Dynamic Island und Home-Leiste.
            .overlay(alignment: .top) {
                if flight == nil {
                    header
                        .padding(.top, WorldStyle.margin)
                        .padding(.leading, proxy.safeAreaInsets.leading + WorldStyle.margin)
                        .padding(.trailing, proxy.safeAreaInsets.trailing + WorldStyle.margin)
                }
            }
            .overlay(alignment: .bottom) {
                if let info, flight == nil, let region = flow.world?.region(info) {
                    infoCard(region)
                        .padding(.bottom, proxy.safeAreaInsets.bottom + WorldStyle.margin)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            // Ein Tippen während der Fahrt springt ans Ziel (Konzept 3.3).
            .overlay {
                if flight != nil {
                    Color.clear.contentShape(Rectangle())
                        .onTapGesture { complete() }
                        .accessibilityLabel(WorldTexts.skipHint)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("world.skip")
                }
            }
        }
        .ignoresSafeArea()
        .background(WorldStyle.sea)
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear(perform: begin)
        .task(id: flight) { await finishFlightLater() }
        .task(id: revealing) { await finishRevealLater() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("world")
    }

    // MARK: Ablauf

    /// Kommt die Karte aus einer Region, fliegt sie heraus; danach (oder gleich)
    /// reißen die Wolken über einer neu offenen Region auf.
    private func begin() {
        // Was die Fahrt zeichnet, liegt entpackt bereit, bevor jemand tippt (D-571).
        MapImageCache.prepare(WorldStyle.image)
        MapImageCache.prepare(WorldStyle.seaImage)
        for region in flow.world?.regions ?? [] { MapImageCache.prepare(WorldStyle.lockedImage(region.id)) }
        WorldStyle.flightCloudsSoft.forEach { MapImageCache.prepare($0) }
        if let entry = flow.worldEntry {
            flight = Flight(region: entry, inbound: false, start: .now)
        } else {
            startRevealIfPending()
        }
    }

    private func startRevealIfPending() {
        guard revealing == nil, let region = flow.pendingReveal else { return }
        // Sofort merken: Wer die Karte mittendrin verlässt, sieht es nicht noch einmal.
        flow.markRevealed(region)
        revealStart = .now
        revealing = region
    }

    private func select(_ region: WorldRegion) {
        guard flight == nil else { return complete() }
        guard revealing == nil else { return }
        let state = flow.worldState(region)
        if state.isEnterable {
            info = nil
            AudioDirector.shared.play(.regionEntered)
            // Die Regionskarte entpackt im Hintergrund, während die Kamera fährt (D-571).
            if let campaign = WorldConfig.campaign(of: region, in: flow.campaigns) {
                MapImageCache.prepare(CampaignStyle.mapImage(for: campaign.id))
            }
            TransitionProbe.shared.begin("hinein", seconds: (WorldStyle.inbound + WorldStyle.arrivalFade) * Self.slowdown + WorldStyle.flightMeasureTail)
            flight = Flight(region: region.id, inbound: true, start: .now)
        } else {
            AudioDirector.shared.play(.regionLocked)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { info = region.id }
            shaken = region.id
        }
    }

    private var flightDuration: Double {
        guard let flight else { return 0 }
        if reduceMotion { return WorldStyle.reducedMotion }
        // Hinein endet am Schnitt; den Rest zeigt die Regionskarte (Weiß klärt sich, Knoten fallen).
        return (flight.inbound ? WorldStyle.whitePeak : WorldStyle.outbound) * Self.slowdown
    }

    /// `--e2e-zeitlupe N` dehnt Fahrt und Aufreißen in den End-zu-End-Tests. Ohne sie ist das
    /// Überspringen ein Wettlauf: Der Knopf lebt nur 0,9 s und war auf PR #158
    /// zwischen Finden und Tippen schon weg. Nur im Debug-Bau, damit kein
    /// ausgelieferter Bau einen Schalter für das Tempo hat.
    static var slowdown: Double {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "--e2e-zeitlupe"), index + 1 < arguments.count,
           let value = Double(arguments[index + 1]), value >= 1, value.isFinite {
            return value
        }
        #endif
        return 1
    }

    private func finishFlightLater() async {
        guard flight != nil else { return }
        try? await Task.sleep(for: .seconds(flightDuration))
        guard !Task.isCancelled else { return }
        complete()
    }

    private func finishRevealLater() async {
        guard revealing != nil else { return }
        // Der Klang setzt ein, wenn die Wolken zu ziehen beginnen (Konzept 3.4, Schritt 4).
        try? await Task.sleep(for: .seconds(1.6 * Self.slowdown))
        guard !Task.isCancelled else { return }
        AudioDirector.shared.play(.regionRevealed)
        try? await Task.sleep(for: .seconds((WorldStyle.reveal - 1.6) * Self.slowdown))
        guard !Task.isCancelled else { return }
        revealing = nil
    }

    /// Ans Ende der Fahrt: hinein öffnet die Regionskarte, heraus steht die Welt.
    private func complete() {
        guard let current = flight else { return }
        flight = nil
        if current.inbound {
            flow.enterRegion(current.region)
        } else {
            flow.finishWorldEntry()
            startRevealIfPending()
        }
    }

    // MARK: Rechnung

    private func flightFrame(at date: Date) -> WorldFlight.Frame {
        guard let flight else { return WorldFlight.Frame(zoom: 0, clouds: 0, white: 0) }
        let elapsed = date.timeIntervalSince(flight.start) / Self.slowdown
        if reduceMotion {
            let t = WorldFlight.ease(elapsed / WorldStyle.reducedMotion)
            return WorldFlight.Frame(zoom: 0, clouds: 0, white: flight.inbound ? t : 1 - t)
        }
        return flight.inbound ? WorldFlight.inbound(elapsed / WorldStyle.inbound)
            : WorldFlight.outbound(elapsed / WorldStyle.outbound)
    }

    private func camera(for frame: WorldFlight.Frame, size: CGSize, safeArea: EdgeInsets,
                        image: CGRect) -> WorldFlight.Camera {
        guard let flight, let region = flow.world?.region(flight.region),
              let campaign = WorldConfig.campaign(of: region, in: flow.campaigns) else { return .identity }
        let focus = flow.arrivalNode(in: campaign).position
        let landing = WorldFlight.target(in: size, leading: safeArea.leading, trailing: safeArea.trailing, focus: focus)
        // Etwas zu weit fahren; die Regionskarte federt von dort zurück (D-575).
        let overshoot = reduceMotion ? 1 : WorldStyle.arrivalOvershoot
        let target = WorldFlight.Camera.onto(WorldFlight.rect(region.rect, in: image),
                                             WorldFlight.overshoot(landing, about: CampaignMapView.point(focus, in: landing), by: overshoot))
        return WorldFlight.Camera.identity.blended(with: target, frame.zoom)
    }

    private func revealState(at date: Date) -> WorldFlight.Reveal {
        guard revealing != nil else { return WorldFlight.Reveal(road: 1, clouds: 1, title: 0) }
        if reduceMotion { return WorldFlight.Reveal(road: 1, clouds: 1, title: 1) }
        // Die Zeitlupe gilt auch hier: Der Titel steht sonst nur 1,8 s, und auf PR #162
        // war er zwischen Finden und Lesen des Labels schon wieder weg.
        return WorldFlight.reveal(at: date.timeIntervalSince(revealStart) / Self.slowdown)
    }

    /// Wie viel Wolke über einer Region liegt: gesperrt ganz, beim Aufreißen weniger.
    private func cloudCover(_ region: WorldRegion, reveal: WorldFlight.Reveal) -> CGFloat {
        if revealing == region.id { return 1 - reveal.clouds }
        return flow.worldState(region).isRevealed ? 0 : 1
    }

    // MARK: Bild

    private func worldLayer(image: CGRect, reveal: WorldFlight.Reveal, time: Double,
                            rim: String, rimStrength: CGFloat, detail: (String, CGFloat)?) -> some View {
        let regions = flow.world?.regions ?? []
        return ZStack(alignment: .topLeading) {
            worldImage(image)
            // Die gemalte Regionskarte liegt in ihrem Rechteck der Welt (D-572): Beim
            // Heranfahren übernimmt sie, bevor das Weltbild unscharf wird, und ist am Schnitt
            // schon genau das Bild, das die Regionskarte zeigt.
            if let detail, detail.1 > 0, let region = flow.world?.region(detail.0) {
                regionDetail(region, image: image).opacity(Double(detail.1))
            }
            // Gesperrtes ist grau und dunkler: Farbe ist das, was man sich verdient.
            ForEach(regions, id: \.id) { region in
                let cover = cloudCover(region, reveal: reveal)
                if cover > 0 {
                    shadedRegion(region, image: image).opacity(Double(cover))
                }
            }
            road(image: image, reveal: reveal)
            ForEach(regions, id: \.id) { region in
                let cover = cloudCover(region, reveal: reveal)
                if cover > 0 {
                    cloudBank(region, image: image, cover: cover, time: time)
                }
            }
            ForEach(regions, id: \.id) { region in
                regionButton(region, image: image, rim: region.id == rim ? rimStrength : 0)
            }
        }
    }

    /// Meer und Weltbild über `MapImageCache` (D-571): entpackt, ohne Kataloganfrage je Bild.
    @ViewBuilder private func worldImage(_ image: CGRect) -> some View {
        if let sea = Image.map(WorldStyle.seaImage) {
            let canvas = WorldFlight.canvasRect(around: image, canvasAspect: WorldStyle.canvasAspect)
            sea
                .resizable()
                .frame(width: canvas.width, height: canvas.height)
                .offset(x: canvas.minX, y: canvas.minY)
                .accessibilityHidden(true)
        }
        if let world = Image.map(WorldStyle.image) {
            world
                .resizable()
                .frame(width: image.width, height: image.height)
                .offset(x: image.minX, y: image.minY)
                .accessibilityHidden(true)
        } else {
            WorldStyle.sea.frame(width: image.width, height: image.height).offset(x: image.minX, y: image.minY)
        }
    }

    @ViewBuilder private func regionDetail(_ region: WorldRegion, image: CGRect) -> some View {
        if let campaign = WorldConfig.campaign(of: region, in: flow.campaigns),
           let map = Image.map(CampaignStyle.mapImage(for: campaign.id)) {
            let rect = WorldFlight.rect(region.rect, in: image)
            map
                .resizable()
                .frame(width: rect.width, height: rect.height)
                .offset(x: rect.minX, y: rect.minY)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private func shadedRegion(_ region: WorldRegion, image: CGRect) -> some View {
        let rect = WorldFlight.rect(region.rect, in: image)
        // Fertiges Bild aus gesperrt.py (D-571): ein Bild statt Entsättigen, Maske und
        // Weichzeichner je Bild. Die alte Rechnung bleibt, falls es fehlt.
        if let baked = Image.map(WorldStyle.lockedImage(region.id)) {
            let margin = rect.width * WorldStyle.lockedMargin
            baked
                .resizable()
                .frame(width: rect.width + 2 * margin, height: rect.height + 2 * margin)
                .offset(x: rect.minX - margin, y: rect.minY - margin)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            computedShade(rect, image: image)
        }
    }

    private func computedShade(_ rect: CGRect, image: CGRect) -> some View {
        Image(WorldStyle.image)
            .resizable()
            .saturation(0)
            .colorMultiply(Color(white: 1 - WorldStyle.lockedShade))
            .frame(width: image.width, height: image.height)
            .mask(
                RoundedRectangle(cornerRadius: rect.width * 0.25)
                    .frame(width: rect.width, height: rect.height)
                    .blur(radius: rect.width * 0.06)
                    .position(x: rect.midX - image.minX, y: rect.midY - image.minY)
            )
            .offset(x: image.minX, y: image.minY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// Goldener Weg zu jeder offenen Region; zur aufreißenden zeichnet er sich (Konzept 3.4, Schritt 3).
    private func road(image: CGRect, reveal: WorldFlight.Reveal) -> some View {
        let world = flow.world
        let regions = world?.regions ?? []
        return ZStack(alignment: .topLeading) {
            ForEach(regions, id: \.id) { region in
                let points = world?.road(to: region.id) ?? []
                let visible = revealing == region.id ? reveal.road : (flow.worldState(region).isRevealed ? 1 : 0)
                if points.count > 1, visible > 0 {
                    let path = Path { path in
                        path.addLines(points.map { CGPoint(x: image.minX + $0.x * image.width, y: image.minY + $0.y * image.height) })
                    }
                    path.trim(from: 0, to: visible)
                        .stroke(UITheme.outline.opacity(0.55),
                                style: StrokeStyle(lineWidth: WorldStyle.roadWidth + 3, lineCap: .round, lineJoin: .round))
                    path.trim(from: 0, to: visible)
                        .stroke(WorldStyle.road,
                                style: StrokeStyle(lineWidth: WorldStyle.roadWidth, lineCap: .round, lineJoin: .round, dash: [10, 6]))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Vier Wolken über der Region, die langsam treiben; beim Aufreißen ziehen sie
    /// nach außen und werden durchsichtig.
    private func cloudBank(_ region: WorldRegion, image: CGRect, cover: CGFloat, time: Double) -> some View {
        let rect = WorldFlight.rect(region.rect, in: image)
        let spots: [(CGFloat, CGFloat, Int)] = [(0.28, 0.32, 0), (0.72, 0.30, 1), (0.40, 0.70, 2), (0.78, 0.72, 0)]
        let width = rect.width * WorldStyle.bankCloud
        let open = 1 - cover
        let shake = shaken == region.id ? sin(time * 40) * 3 : 0
        return ZStack(alignment: .topLeading) {
            ForEach(spots.indices, id: \.self) { index in
                let spot = spots[index]
                let phase = time / WorldStyle.driftPeriod * 2 * .pi + Double(index) * 1.7
                let drift = CGFloat(sin(phase)) * WorldStyle.drift
                // Nach außen, weg von der Mitte der Region.
                let away = CGPoint(x: (spot.0 - 0.5) * rect.width * 1.6 * open, y: (spot.1 - 0.5) * rect.height * 1.6 * open)
                Image(WorldStyle.clouds[spot.2])
                    .resizable()
                    .scaledToFit()
                    .frame(width: width)
                    .position(x: rect.minX + spot.0 * rect.width + drift + away.x + CGFloat(shake),
                              y: rect.minY + spot.1 * rect.height + away.y)
                    .opacity(Double(cover))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func regionButton(_ region: WorldRegion, image: CGRect, rim: CGFloat) -> some View {
        let rect = WorldFlight.rect(region.rect, in: image)
        let state = flow.worldState(region)
        return Button { select(region) } label: {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: rect.width * 0.12)
                    .stroke(WorldStyle.gold.opacity(Double(rim)), lineWidth: WorldStyle.rim)
                    .shadow(color: WorldStyle.gold.opacity(Double(rim)), radius: 8)
                    .contentShape(Rectangle())
                plate(region, state: state)
                    .offset(y: -WorldStyle.plateHeight * 0.5)
            }
            .frame(width: rect.width, height: rect.height)
            .scaleEffect(rim > 0 ? WorldStyle.selectedLift : 1)
        }
        .buttonStyle(.plain)
        .position(x: rect.midX, y: rect.midY)
        .accessibilityLabel(WorldTexts.name(region.id))
        .accessibilityValue(WorldTexts.accessibilityValue(state))
        .accessibilityIdentifier("world.region.\(region.id)")
    }

    /// Holzschild über der Region: Name, darunter Sterne oder „Bald“.
    private func plate(_ region: WorldRegion, state: WorldRegionState) -> some View {
        let detail = WorldTexts.plate(state)
        return HStack(spacing: 6) {
            if case .locked = state {
                Image(systemName: "lock.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(UITheme.parchment)
            }
            Text(WorldTexts.name(region.id))
                .font(UITheme.display(15))
            if !detail.isEmpty {
                if case .comingSoon = state {
                    Text(detail).font(UITheme.bodyHeavy(12)).foregroundStyle(WorldStyle.gold)
                } else {
                    Image(systemName: "star.fill").font(.system(size: 11)).foregroundStyle(WorldStyle.gold)
                    Text(detail).font(UITheme.bodyHeavy(12)).monospacedDigit()
                }
            }
            if case .completed = state {
                Image(systemName: "flag.fill").font(.system(size: 11)).foregroundStyle(UITheme.victory)
            }
        }
        .foregroundStyle(UITheme.cream)
        .padding(.horizontal, 10)
        .frame(height: WorldStyle.plateHeight)
        .woodCard()
        .fixedSize()
        .accessibilityHidden(true)
    }

    /// Vordergrundwolken, die beim Flug an der Kamera vorbeiziehen (Parallaxe, Konzept 3.3).
    private func flightClouds(_ progress: CGFloat, size: CGSize) -> some View {
        let width = size.width * WorldStyle.flightCloud * WorldStyle.softCloudGrowth
        let grow = 1 + progress * 2.2
        let fade = Double(sin(min(max(progress, 0), 1) * .pi)) * 0.95
        // Feste Unschärfe im Bild statt `.blur` mit wachsendem Radius über dem ganzen
        // Schirm (D-571): Tiefe kommt aus Größe und Deckkraft.
        return ZStack {
            // Fernste Ebene: langsamer und blasser, gespiegelt, damit sie keine Doppelgängerin ist.
            cloudImage(WorldStyle.flightCloudsSoft[1], fallback: WorldStyle.clouds[1])
                .resizable().scaledToFit().frame(width: width * 0.7)
                .scaleEffect(x: -1, y: 1)
                .scaleEffect(1 + progress * 2.2 * WorldStyle.farCloudSpeed)
                .opacity(WorldStyle.farCloudOpacity)
                .position(x: size.width * (0.55 + 0.3 * WorldStyle.farCloudSpeed * progress),
                          y: size.height * (0.92 + 0.15 * WorldStyle.farCloudSpeed * progress))
            cloudImage(WorldStyle.flightCloudsSoft[0], fallback: WorldStyle.clouds[2])
                .resizable().scaledToFit().frame(width: width)
                .scaleEffect(grow)
                .position(x: size.width * (0.12 - 0.45 * progress), y: size.height * (0.78 + 0.2 * progress))
            cloudImage(WorldStyle.flightCloudsSoft[1], fallback: WorldStyle.clouds[0])
                .resizable().scaledToFit().frame(width: width * 0.9)
                .scaleEffect(grow)
                .position(x: size.width * (0.9 + 0.45 * progress), y: size.height * (0.2 - 0.25 * progress))
        }
        .opacity(fade)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func cloudImage(_ name: String, fallback: String) -> Image {
        Image.map(name) ?? Image(fallback)
    }

    // MARK: Tafeln

    private var header: some View {
        let stars = flow.worldStars
        return HStack(spacing: 10) {
            Button { flow.showMenu() } label: {
                Label(WorldTexts.back, systemImage: "chevron.left")
            }
            .buttonStyle(ChunkyButtonStyle(kind: .wood, height: 44, fontSize: 17))
            .accessibilityIdentifier("world.back")
            // Kein Titel „Die Welt“ (D-471): Er lag über dem Schild des Eisengipfels,
            // und die Karte sagt selbst, was sie ist.
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                Image(systemName: "star.fill").foregroundStyle(WorldStyle.gold)
                Text("\(stars.earned) / \(stars.maximum)").monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }
            .font(UITheme.bodyHeavy(16))
            .foregroundStyle(UITheme.cream)
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(Capsule().fill(Color.black.opacity(0.45)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(WorldTexts.stars(stars.earned, of: stars.maximum))
            .accessibilityIdentifier("world.stars")
        }
    }

    private func revealTitle(_ region: String) -> some View {
        VStack(spacing: 2) {
            Text(WorldTexts.newRegion.uppercased())
                .font(UITheme.bodyHeavy(13))
                .tracking(2)
                .foregroundStyle(WorldStyle.gold)
            Text(WorldTexts.name(region))
                .font(UITheme.display(40))
                .foregroundStyle(UITheme.cream)
                .shadow(color: UITheme.outline, radius: 0, x: 0, y: 4)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 10)
        .woodCard(highlight: WorldStyle.gold)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(WorldTexts.newRegion): \(WorldTexts.name(region))")
        .accessibilityIdentifier("world.reveal")
    }

    /// Was dort wartet: Thema, Boss, und warum es noch zu ist. Kein Kaufknopf (E13).
    private func infoCard(_ region: WorldRegion) -> some View {
        let state = flow.worldState(region)
        let status: String = switch state {
        case .locked(let reason): WorldTexts.lock(reason)
        case .comingSoon: WorldTexts.soonDetail
        case .open, .completed: ""
        }
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(WorldTexts.name(region.id))
                    .font(UITheme.display(22))
                    .accessibilityIdentifier("world.info.title")
                Text(WorldTexts.teaser(region.id))
                    .font(UITheme.body(14))
                    .fixedSize(horizontal: false, vertical: true)
                Text(status)
                    .font(UITheme.bodyHeavy(14))
                    .foregroundStyle(WorldStyle.gold)
                    .accessibilityIdentifier("world.info.status")
            }
            Button { withAnimation { info = nil; shaken = nil } } label: {
                Image(systemName: "xmark").font(.system(size: 14, weight: .heavy))
            }
            .buttonStyle(ChunkyButtonStyle(kind: .wood, height: 36, fontSize: 14))
            .accessibilityLabel(WorldTexts.close)
            .accessibilityIdentifier("world.info.close")
        }
        .frame(width: WorldStyle.infoWidth, alignment: .leading)
        .woodPanel(padding: 14)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("world.info")
    }
}
