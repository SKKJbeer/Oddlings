import OddlingsCore
import SwiftUI

/// Erstwahl der Helden-Sammlung. Die Figur ist fest definiert – keine
/// Namens-, Rassen- oder Porträtbearbeitung. Später freigeschaltete Helden
/// erscheinen bereits hier als Vorschau auf die Sammlung.
struct AvatarSetupView: View {
    let flow: AppFlow

    @State private var selected: HeroID = .brokk

    private var selectedHero: HeroDefinition? {
        flow.heroes?.hero(selected)
    }

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .top, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Wähle deinen Helden")
                            .font(UITheme.display(30))
                            .foregroundStyle(UITheme.coin)
                            .shadow(color: UITheme.outline, radius: 0, x: 0, y: 3)
                        Text("Jeder Held kämpft anders. Schalte neue Legenden frei und meistere ihre Kräfte.")
                            .font(UITheme.body(14))
                            .foregroundStyle(UITheme.parchment)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(flow.allHeroes) { hero in
                                HeroSetupCard(hero: hero, selected: selected == hero.id,
                                              unlocked: flow.isHeroUnlocked(hero.id),
                                              totalStars: flow.progress.totalStars) {
                                    selected = hero.id
                                }
                            }
                        }
                        .padding(.vertical, 4)
                        .padding(.horizontal, 2)
                    }
                    .accessibilityIdentifier("setup.hero.collection")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                preview
                    .frame(width: min(geometry.size.width * 0.31, 270))
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 16)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .background(PaintedBackdrop())
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("setup")
    }

    private var preview: some View {
        VStack(spacing: 10) {
            if let hero = selectedHero {
                PortraitView(portrait: AvatarPortraits.resolve(hero.portrait, race: hero.race), size: 126, selected: true)
                    .shadow(color: UITheme.outline.opacity(0.7), radius: 12, x: 0, y: 6)
                    .padding(.top, 4)
                VStack(spacing: 1) {
                    Text(hero.name)
                        .font(UITheme.display(27))
                        .foregroundStyle(UITheme.cream)
                        .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
                    Text(hero.title.uppercased())
                        .font(UITheme.bodyHeavy(12))
                        .tracking(1.7)
                        .foregroundStyle(UITheme.coin)
                    Text(hero.role)
                        .font(UITheme.body(12))
                        .foregroundStyle(UITheme.parchment)
                }
                Text(hero.description)
                    .font(UITheme.body(13))
                    .foregroundStyle(UITheme.cream)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineLimit(4)
                VStack(alignment: .leading, spacing: 4) {
                    Label(hero.ability.displayName ?? BattleTexts.ability(hero.ability.kind), systemImage: BattleStyle.abilitySymbol(hero.ability.kind))
                        .font(UITheme.display(17))
                        .foregroundStyle(UITheme.coin)
                    Text(hero.ability.displayDescription ?? hero.description)
                        .font(UITheme.body(11))
                        .foregroundStyle(UITheme.parchment)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .woodCard(highlight: UITheme.coin)
                Spacer(minLength: 0)
                Button {
                    _ = flow.createAvatar(heroID: hero.id)
                } label: {
                    Label("Mit \(hero.name) beginnen", systemImage: "swords")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(ChunkyButtonStyle(kind: .gold, height: 54, fontSize: 18))
                .disabled(!flow.isHeroUnlocked(hero.id))
                .accessibilityIdentifier("setup.confirm")
            }
        }
        .padding(12)
        .frame(maxHeight: .infinity)
        .woodPanel(padding: 12)
    }
}

private struct HeroSetupCard: View {
    let hero: HeroDefinition
    let selected: Bool
    let unlocked: Bool
    let totalStars: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                ZStack(alignment: .topTrailing) {
                    PortraitView(portrait: AvatarPortraits.resolve(hero.portrait, race: hero.race),
                                 size: 82, selected: selected)
                    if !unlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(UITheme.cream)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(UITheme.outline))
                            .overlay(Circle().stroke(UITheme.coin, lineWidth: 1.5))
                            .offset(x: 4, y: -4)
                    }
                }
                VStack(spacing: 1) {
                    Text(hero.name)
                        .font(UITheme.display(18))
                        .foregroundStyle(selected ? UITheme.coin : UITheme.cream)
                    Text(hero.title)
                        .font(UITheme.bodyHeavy(11))
                        .foregroundStyle(UITheme.parchment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Text(unlocked ? (hero.unlockStars == 0 ? "Startheld" : "Freigeschaltet")
                              : "Noch \(max(0, hero.unlockStars - totalStars)) ★")
                    .font(UITheme.bodyHeavy(10))
                    .foregroundStyle(unlocked ? UITheme.fresh : UITheme.coin)
                    .lineLimit(1)
            }
            .frame(width: 122, height: 152)
            .padding(8)
            .woodCard(highlight: selected ? UITheme.coin : nil)
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityLabel("\(hero.name), \(hero.title), " + (unlocked ? "freigeschaltet" : "gesperrt ab \(hero.unlockStars) Sternen"))
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("setup.hero.\(hero.id.rawValue)")
    }
}
