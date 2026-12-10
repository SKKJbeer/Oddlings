import CoreGraphics
import Foundation
import OddlingsCore

/// Rechnung der Fahrt zwischen Welt und Region (W-1, Konzept 3.3). Rein, damit die
/// App-Tests sie ohne Bildschirm prüfen: Wo die Kamera zu jeder Zeit steht und wie
/// weiß das Bild ist, folgt allein aus der Zeit.
enum WorldFlight {
    /// Lage des Weltbilds im Schirm: eingepasst wie die Regionskarte (D-213), nie
    /// beschnitten, damit jede Region sichtbar bleibt.
    static func imageRect(in size: CGSize, aspect: CGFloat) -> CGRect {
        let width = min(size.width, size.height * aspect)
        let height = width / aspect
        return CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2, width: width, height: height)
    }

    /// Leinwand des Meers um das Weltbild (D-470): gleiche Höhe und Mitte, nur breiter.
    /// Auf jedem iPhone quer reicht sie über beide Seiten hinaus; das Weltbild darin
    /// bleibt eingepasst und damit ganz zu sehen.
    static func canvasRect(around image: CGRect, canvasAspect: CGFloat) -> CGRect {
        let width = image.height * canvasAspect
        return CGRect(x: image.midX - width / 2, y: image.minY, width: width, height: image.height)
    }

    /// Ein Rechteck der Welt (Anteile) im Schirm.
    static func rect(_ region: WorldRect, in image: CGRect) -> CGRect {
        CGRect(x: image.minX + region.x * image.width, y: image.minY + region.y * image.height,
               width: region.width * image.width, height: region.height * image.height)
    }

    /// Wo die Regionskarte nach der Fahrt liegt: genau dort, wo `CampaignMapView`
    /// sie beim Öffnen zeichnet (randlos, um den gewählten Knoten gelegt, D-472).
    /// Darauf zielt die Kamera, damit der Wechsel ein Match-Cut ist und kein Sprung (D-345).
    static func target(in size: CGSize, leading: CGFloat = 0, trailing: CGFloat = 0, focus: Point) -> CGRect {
        let camera = CampaignMapView.camera(size: size, leading: leading, trailing: trailing)
        return camera.rect(origin: camera.centered(on: focus))
    }

    /// Kamera als Vergrößerung um die linke obere Ecke und Verschiebung: Bei
    /// `zoom` 1 liegt `from` genau auf `to`, bei 0 steht die Welt ganz da.
    struct Camera: Equatable {
        var scale: CGFloat
        var offset: CGSize

        static let identity = Camera(scale: 1, offset: .zero)

        static func onto(_ from: CGRect, _ to: CGRect) -> Camera {
            let scale = to.width / max(from.width, 1)
            return Camera(scale: scale, offset: CGSize(width: to.minX - from.minX * scale,
                                                       height: to.minY - from.minY * scale))
        }

        /// Zwischenstand. Die Vergrößerung wächst geometrisch, damit die Fahrt
        /// gleichmäßig wirkt und nicht am Ende springt.
        func blended(with other: Camera, _ t: CGFloat) -> Camera {
            let t = min(max(t, 0), 1)
            let scale = self.scale * pow(other.scale / self.scale, t)
            // Die Verschiebung folgt der Vergrößerung, damit der Zielpunkt still steht.
            let share = abs(other.scale - self.scale) < 0.0001 ? t : (scale - self.scale) / (other.scale - self.scale)
            return Camera(scale: scale, offset: CGSize(
                width: offset.width + (other.offset.width - offset.width) * share,
                height: offset.height + (other.offset.height - offset.height) * share))
        }

        func apply(_ point: CGPoint) -> CGPoint {
            CGPoint(x: point.x * scale + offset.width, y: point.y * scale + offset.height)
        }
    }

    /// Ein Bild der Fahrt.
    struct Frame: Equatable {
        /// 0 = Welt, 1 = Region füllt das Ziel.
        var zoom: CGFloat
        /// Vordergrundwolken: 0 = am Rand, 1 = an der Kamera vorbei.
        var clouds: CGFloat
        /// Wolkenschleier, durch den der Schnitt geht, 0…1; die Ansicht deckt damit
        /// höchstens `WorldStyle.hazePeak` (D-573), bei „Bewegung reduzieren“ ganz.
        var white: CGFloat
        /// Gemalte Regionskarte in ihrem Rechteck der Welt, 0…1 (D-572): Sie ersetzt das
        /// vergrößerte Weltbild, bevor es unscharf wird.
        var detail: CGFloat = 0
    }

    /// Hinein (Tabelle 3.3): Zoom ab 0,15 s, weich an und aus; Vordergrundwolken
    /// ab 0,4 s doppelt so schnell; Weiß von 0,7 s bis zum Höhepunkt bei 0,9 s,
    /// dann liegt die Regionskarte darunter. Zeit in Anteilen von `inbound`.
    static func inbound(_ t: Double) -> Frame {
        let time = t * WorldStyle.inbound
        let zoom = ease((time - 0.15) / (WorldStyle.whitePeak - 0.15))
        let clouds = ease((time - 0.4) / (WorldStyle.whitePeak - 0.4))
        let white = ease((time - 0.7) / (WorldStyle.whitePeak - 0.7))
        let detail = ease((time - WorldStyle.detailStart) / (WorldStyle.whitePeak - WorldStyle.detailLead - WorldStyle.detailStart))
        return Frame(zoom: zoom, clouds: clouds, white: white, detail: detail)
    }

    /// Heraus: dieselbe Fahrt rückwärts, schneller (1,1 s). Erst klärt sich das Weiß,
    /// dann zieht die Kamera heraus.
    static func outbound(_ t: Double) -> Frame {
        let time = t * WorldStyle.outbound
        let white = 1 - ease(time / 0.35)
        let zoom = 1 - ease((time - 0.1) / (WorldStyle.outbound - 0.1))
        let clouds = 1 - ease(time / 0.6)
        // Die Regionskarte bleibt scharf, bis die Welt wieder klein genug ist (D-572).
        let detail = 1 - ease((time - WorldStyle.detailLead) / (WorldStyle.whitePeak - WorldStyle.detailLead - WorldStyle.detailStart))
        return Frame(zoom: zoom, clouds: clouds, white: white, detail: detail)
    }

    /// Bogen der Fahrt (D-574): 0 an Start und Ziel, 1 in der Mitte. Abtauchen und Neigung
    /// wachsen damit, am Ziel stehen beide auf null, sonst wäre der Schnitt kein Match-Cut.
    static func arc(_ zoom: CGFloat) -> CGFloat {
        sin(min(max(zoom, 0), 1) * .pi)
    }

    /// Ziel mit Nachfedern (D-575): das Rechteck der Regionskarte um `factor` um `point`
    /// vergrößert. Die Regionskarte beginnt dort und federt auf ihre Lage zurück.
    static func overshoot(_ rect: CGRect, about point: CGPoint, by factor: CGFloat) -> CGRect {
        CGRect(x: point.x - (point.x - rect.minX) * factor, y: point.y - (point.y - rect.minY) * factor,
               width: rect.width * factor, height: rect.height * factor)
    }

    /// Weich an, schnell in der Mitte, weich aus; außerhalb 0…1 festgehalten.
    static func ease(_ x: Double) -> CGFloat {
        let x = min(max(x, 0), 1)
        return CGFloat(x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2)
    }

    /// Das Aufreißen (Konzept 3.4) in Phasen; Zeit in Sekunden ab Beginn.
    struct Reveal: Equatable {
        /// Goldener Weg von der vorigen Region her, 0…1.
        var road: CGFloat
        /// Wolkenbank zieht ab, Farbe kommt, 0…1.
        var clouds: CGFloat
        /// Titel „Neue Region“, 0…1 (Deckkraft).
        var title: CGFloat
    }

    static func reveal(at time: Double) -> Reveal {
        Reveal(road: ease((time - 0.3) / 1.5),
               clouds: ease((time - 1.6) / 1.2),
               title: time < 2.6 ? ease((time - 2.4) / 0.2) : 1 - ease((time - (WorldStyle.reveal - 0.4)) / 0.4))
    }
}
