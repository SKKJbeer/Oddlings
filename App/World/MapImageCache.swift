import SwiftUI
import UIKit

/// Fertig entpackte Kartenbilder (W-2, D-571). Die Regionskarte (2400 × 1500) wurde
/// bis 0.87.0 erst beim ersten Zeichnen auf dem Hauptfaden entpackt, genau am Schnitt
/// der Fahrt; das ruckelte. Jetzt entpackt sie im Hintergrund, sobald die Fahrt
/// beginnt, und Welt- und Regionskarte zeichnen dasselbe fertige Bild.
/// Die einzige Stelle, die Kartenbilder lädt.
@MainActor
enum MapImageCache {
    private static var ready: [String: UIImage] = [:]
    private static var pending: Set<String> = []

    /// Das Bild, entpackt, sobald es fertig ist; vorher das Bild aus dem Katalog.
    /// `nil`, wenn es im Katalog fehlt.
    static func image(_ name: String) -> UIImage? {
        ready[name] ?? UIImage(named: name)
    }

    /// Ob das Bild schon entpackt bereitliegt (für Tests und die Messung).
    static func isReady(_ name: String) -> Bool { ready[name] != nil }

    /// Entpackt das Bild im Hintergrund; ein zweiter Aufruf tut nichts.
    static func prepare(_ name: String) {
        guard ready[name] == nil, !pending.contains(name), let raw = UIImage(named: name) else { return }
        pending.insert(name)
        Task {
            let prepared = await raw.byPreparingForDisplay()
            ready[name] = prepared ?? UIImage(named: name)
            pending.remove(name)
        }
    }
}

extension Image {
    /// Kartenbild über `MapImageCache`; `nil`, wenn es im Katalog fehlt.
    @MainActor
    static func map(_ name: String) -> Image? {
        MapImageCache.image(name).map { Image(uiImage: $0) }
    }
}
