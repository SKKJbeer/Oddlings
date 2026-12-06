import SpriteKit
import UIKit

/// Gras vor dem Turmfuß als fertiges Bild (L-1, D-308). Vorher schnitt ein
/// `SKCropNode` je Turm den Boden in jedem Bild neu mit der Halmmaske aus; das
/// kostet auf dem Gerät je Turm einen Schablonendurchgang und unterbricht das
/// Bündeln der Zeichenaufrufe. Hier geschieht derselbe Schnitt einmal beim
/// Bauen und beim Bildwechsel, mit Core Graphics.
@MainActor
enum GrassBake {
    struct Result {
        let ground: SKTexture
        let shadow: SKTexture?
    }

    /// Pixel je Punkt der gebackenen Bilder: so scharf wie der gemalte Boden auf
    /// dem größten Gerät (@3x).
    static let scale: CGFloat = 3

    /// - Parameters:
    ///   - ground: Name des gemalten Bodens im Katalog.
    ///   - rect: Ausschnitt in Texturkoordinaten (SpriteKit: Ursprung unten links).
    ///   - mask: Name der Halmmaske; ihre Deckkraft bestimmt, was vom Boden bleibt.
    ///   - side: Seite des Turmquadrats in Punkten, Fuß bei (0,5 · side, 0,2 · side).
    ///   - shadow: Name des Turmschattens; er wird mit derselben Maske geschnitten.
    ///   - shadowSide: Seite des Schattenquadrats, Mitte auf dem Fuß.
    static func bake(ground: String, rect: CGRect, mask: String, side: CGFloat,
                     shadow: String?, shadowSide: CGFloat) -> Result? {
        guard side > 0, let groundImage = UIImage(named: ground)?.cgImage,
              let maskImage = UIImage(named: mask) else { return nil }
        let width = CGFloat(groundImage.width), height = CGFloat(groundImage.height)
        // CGImage zählt y von oben, die Textur von unten.
        let pixels = CGRect(x: rect.minX * width, y: (1 - rect.maxY) * height,
                            width: rect.width * width, height: rect.height * height).integral
        guard let piece = groundImage.cropping(to: pixels) else { return nil }
        let size = CGSize(width: side, height: side)
        let frame = CGRect(origin: .zero, size: size)
        let groundBaked = render(size: size) { context in
            // UIKit-Kontext zählt y nach unten; CGImage zeichnet sonst kopfüber.
            context.saveGState()
            context.translateBy(x: 0, y: side)
            context.scaleBy(x: 1, y: -1)
            context.draw(piece, in: frame)
            context.restoreGState()
            maskImage.draw(in: frame, blendMode: .destinationIn, alpha: 1)
        }
        var shadowTexture: SKTexture?
        if let shadow, shadowSide > 0, let shadowImage = UIImage(named: shadow) {
            let footInImage = CGPoint(x: side * 0.5, y: side * 0.8)
            let shadowFrame = CGRect(x: footInImage.x - shadowSide / 2, y: footInImage.y - shadowSide / 2,
                                     width: shadowSide, height: shadowSide)
            let shadowBaked = render(size: size) { _ in
                shadowImage.draw(in: shadowFrame)
                maskImage.draw(in: frame, blendMode: .destinationIn, alpha: 1)
            }
            shadowTexture = SKTexture(image: shadowBaked)
        }
        return Result(ground: SKTexture(image: groundBaked), shadow: shadowTexture)
    }

    private static func render(size: CGSize, _ draw: (CGContext) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { draw($0.cgContext) }
    }
}
