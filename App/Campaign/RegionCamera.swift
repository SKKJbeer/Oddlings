import CoreGraphics
import OddlingsCore

/// Wo das Bild der Regionskarte auf dem Schirm liegt (D-472, Konzept
/// v-1-ganzer-bildschirm.md). Rein, damit die App-Tests jedes iPhone-Format ohne
/// Bildschirm prüfen: Die Karte deckt immer den ganzen Schirm, die Tafel liegt rechts
/// darüber, und der gewählte Knoten steht in der freien Fläche links davon.
///
/// Koordinaten wie in SwiftUI, Ursprung links oben, in Punkten des ganzen Schirms
/// (die Ansicht ignoriert die sichere Fläche, damit das Bild bis an jeden Rand reicht).
struct RegionCamera: Equatable {
    /// Ganzer Schirm.
    let size: CGSize
    /// Sichere Fläche links (Dynamic Island im Querformat).
    let leading: CGFloat
    /// Breite der Tafel samt sicherer Fläche rechts; sie deckt die Karte dort zu.
    let panel: CGFloat
    /// Seitenverhältnis des Kartenbilds.
    let aspect: CGFloat

    init(size: CGSize, leading: CGFloat = 0, panel: CGFloat, aspect: CGFloat = CampaignStyle.mapAspect) {
        self.size = size
        self.leading = leading
        self.panel = panel
        self.aspect = aspect
    }

    /// Bildgröße: gerade so groß, dass es den ganzen Schirm deckt, nie verzerrt.
    var imageSize: CGSize {
        let width = max(size.width, size.height * aspect)
        return CGSize(width: width, height: width / aspect)
    }

    /// Fläche, in der ein Knoten ganz zu sehen und anzutippen ist: rechts endet sie
    /// an der Tafel, links an der sicheren Fläche.
    var free: CGRect {
        CGRect(x: leading, y: 0, width: max(size.width - panel - leading, 1), height: size.height)
    }

    /// Grenzen der linken oberen Bildecke. Oben und unten deckt das Bild den Schirm
    /// immer; rechts darf es unter die Tafel zurückweichen, aber nie davor. Links darf
    /// es höchstens um die sichere Fläche hereinrücken, damit der erste Knoten nicht
    /// unter der Dynamic Island liegt; den Streifen davor füllt das gespiegelte Bild.
    var bounds: (x: ClosedRange<CGFloat>, y: ClosedRange<CGFloat>) {
        let image = imageSize
        let minX = min(size.width - panel - image.width, 0)
        let minY = min(size.height - image.height, 0)
        return (minX...max(leading, minX), minY...0)
    }

    func clamped(_ origin: CGPoint) -> CGPoint {
        let limit = bounds
        return CGPoint(x: min(max(origin.x, limit.x.lowerBound), limit.x.upperBound),
                       y: min(max(origin.y, limit.y.lowerBound), limit.y.upperBound))
    }

    /// Bildecke, bei der der Punkt (Anteile des Bilds) in der Mitte der freien Fläche
    /// steht, soweit die Ränder es zulassen. So öffnet die Karte beim Ankommen.
    func centered(on point: Point) -> CGPoint {
        let image = imageSize
        return clamped(CGPoint(x: free.midX - CGFloat(point.x) * image.width,
                               y: free.midY - CGFloat(point.y) * image.height))
    }

    /// Kleinste Verschiebung, die den Punkt mit `margin` Abstand in die freie Fläche
    /// holt. Liegt er schon dort, bleibt die Karte stehen: Ein Tippen auf einen
    /// sichtbaren Knoten soll ihn nicht unter dem Finger wegziehen.
    func revealing(_ point: Point, from origin: CGPoint, margin: CGFloat) -> CGPoint {
        let image = imageSize
        let at = CGPoint(x: origin.x + CGFloat(point.x) * image.width, y: origin.y + CGFloat(point.y) * image.height)
        let area = free.insetBy(dx: min(margin, free.width / 2), dy: min(margin, free.height / 2))
        var next = origin
        if at.x < area.minX { next.x += area.minX - at.x }
        if at.x > area.maxX { next.x -= at.x - area.maxX }
        if at.y < area.minY { next.y += area.minY - at.y }
        if at.y > area.maxY { next.y -= at.y - area.maxY }
        return clamped(next)
    }

    func rect(origin: CGPoint) -> CGRect {
        CGRect(origin: clamped(origin), size: imageSize)
    }

    /// Ein Knoten auf dem Schirm.
    func point(_ position: Point, origin: CGPoint) -> CGPoint {
        let rect = rect(origin: origin)
        return CGPoint(x: rect.minX + CGFloat(position.x) * rect.width, y: rect.minY + CGFloat(position.y) * rect.height)
    }
}
