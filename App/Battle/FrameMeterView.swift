import SwiftUI

/// Bildrate unten links (L-1, D-303): Mission und Welle, Bilder je Sekunde,
/// Ruckler über 50 ms und das längste Bild seit Beginn. Damit sieht man beim
/// Spielen, wo es ruckelt, statt es hinterher schätzen zu müssen.
struct FrameMeterView: View {
    let meter: FrameMeter
    let mission: String
    let wave: Int

    var body: some View {
        Text(BattleTexts.frameMeter(mission: mission, wave: wave, fps: meter.fps, hitches: meter.hitches,
                                    worstMS: meter.worstMS, sceneMS: meter.sceneMS))
            .font(UITheme.body(12))
            .monospacedDigit()
            .foregroundStyle(meter.hitches > 0 ? UITheme.goldFace : UITheme.parchment)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(UITheme.outline.opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(BattleTexts.frameMeterLabel)
            .accessibilityValue("fps=\(Int(meter.fps.rounded())) ruckler=\(meter.hitches)")
            .accessibilityIdentifier("battle.frameMeter")
    }
}
