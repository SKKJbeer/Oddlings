import OddlingsCore
import SwiftUI

/// Heldenmenü: feste Sammlung links identifiziert den aktiven Helden, rechts
/// werden Helden freigeschaltet oder ihre individuellen Fertigkeiten gemeistert.
struct AvatarScreen: View {
    let flow: AppFlow
    @State private var section: AppFlow.AvatarSection

    init(flow: AppFlow) {
        self.flow = flow
        _section = State(initialValue: flow.avatarSection)
    }

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .top, spacing: 16) {
                if let hero = flow.selectedHero {
                    heroShowcase(hero)
                        .frame(width: min(238, geometry.size.width * 0.29))
                    VStack(alignment: .leading, spacing: 10) {
                        tabs
                        Group {
                            switch section {
                            case .heroes: roster
                            case .skills: skillTree(hero)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .woodPanel(padding: 14)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .background(PaintedBackdrop())
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("avatar.screen")
    }

    private func heroShowcase(_ hero: HeroDefinition) -> some View {
        VStack(spacing: 9) {
            Button { flow.closeAvatar() } label: {
                RingButtonFace(highlighted: false, tint: UITheme.woodRim, size: 44) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(UITheme.cream)
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel(AvatarTexts.back)
            .accessibilityIdentifier("avatar.back")

            PortraitView(portrait: AvatarPortraits.resolve(hero.portrait, race: hero.race),
                         size: 132, selected: true)
                .shadow(color: UITheme.outline.opacity(0.65), radius: 12, x: 0, y: 6)

            VStack(spacing: 1) {
                Text(hero.name)
                    .font(UITheme.display(29))
                    .foregroundStyle(UITheme.cream)
                    .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(hero.title.uppercased())
                    .font(UITheme.bodyHeavy(12))
                    .tracking(1.7)
                    .foregroundStyle(UITheme.coin)
                Text(hero.role)
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }

            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .foregroundStyle(UITheme.coin)
                Text(AvatarTexts.masteryPoints(flow.masteryPoints))
                    .font(UITheme.bodyHeavy(13))
                    .foregroundStyle(UITheme.cream)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(UITheme.outline.opacity(0.65)))

            VStack(spacing: 4) {
                Text("\(flow.allHeroes.filter { flow.isHeroUnlocked($0.id) }.count) / \(flow.allHeroes.count) Helden")
                    .font(UITheme.bodyHeavy(13))
                    .foregroundStyle(UITheme.cream)
                Text("Sammlung")
                    .font(UITheme.body(11))
                    .foregroundStyle(UITheme.parchment)
            }
            .frame(maxWidth: .infinity)

            if let next = flow.allHeroes.filter({ !flow.isHeroUnlocked($0.id) }).min(by: { $0.unlockStars < $1.unlockStars }) {
                let remaining = max(0, next.unlockStars - flow.progress.totalStars)
                let ratio = min(1, Double(flow.progress.totalStars) / Double(max(1, next.unlockStars)))
                VStack(spacing: 4) {
                    Text("Nächster Held")
                        .font(UITheme.body(11))
                        .foregroundStyle(UITheme.parchment)
                    Text(next.name)
                        .font(UITheme.display(18))
                        .foregroundStyle(UITheme.coin)
                    Text("Noch \(remaining) Sterne")
                        .font(UITheme.bodyHeavy(11))
                        .foregroundStyle(UITheme.cream)
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(UITheme.woodShade)
                            Capsule().fill(UITheme.coin).frame(width: proxy.size.width * ratio)
                        }
                    }
                    .frame(height: 7)
                }
                .padding(9)
                .frame(maxWidth: .infinity)
                .woodCard()
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxHeight: .infinity)
        .woodPanel(padding: 10)
    }

    private var tabs: some View {
        HStack(spacing: 24) {
            tab(AvatarTexts.heroes, target: .heroes, id: "avatar.tab.heroes")
            tab(AvatarTexts.skills, target: .skills, id: "avatar.tab.skills")
            Spacer(minLength: 0)
            Text(AvatarTexts.masteryPoints(flow.masteryPoints))
                .font(UITheme.bodyHeavy(12))
                .foregroundStyle(UITheme.coin)
                .lineLimit(1)
                .accessibilityIdentifier("hero.mastery.points")
        }
    }

    private func tab(_ title: String, target: AppFlow.AvatarSection, id: String) -> some View {
        let active = section == target
        return Button { section = target } label: {
            Text(title)
                .font(UITheme.display(23))
                .foregroundStyle(active ? UITheme.coin : UITheme.parchment.opacity(0.75))
                .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
                .padding(.bottom, 5)
                .overlay(alignment: .bottom) {
                    Capsule()
                        .fill(active ? UITheme.coin : .clear)
                        .frame(height: 3)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(id)
    }

    private var roster: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Deine Helden")
                        .font(UITheme.display(22))
                        .foregroundStyle(UITheme.coin)
                    Text(AvatarTexts.heroIntro)
                        .font(UITheme.body(12))
                        .foregroundStyle(UITheme.parchment)
                }
                Spacer()
            }
            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 12)], spacing: 12) {
                    ForEach(flow.allHeroes) { hero in
                        HeroRosterCard(hero: hero,
                                       selected: flow.avatar?.heroID == hero.id,
                                       unlocked: flow.isHeroUnlocked(hero.id),
                                       totalStars: flow.progress.totalStars) {
                            _ = flow.chooseHero(hero.id)
                            section = .skills
                        }
                    }
                }
                .padding(.vertical, 3)
                .padding(.horizontal, 2)
            }
            .accessibilityIdentifier("hero.roster")
        }
    }

    private func skillTree(_ hero: HeroDefinition) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(hero.ability.displayName ?? BattleTexts.ability(hero.ability.kind))
                        .font(UITheme.display(22))
                        .foregroundStyle(UITheme.coin)
                        .accessibilityIdentifier("hero.ability.name")
                    Text(hero.ability.displayDescription ?? hero.description)
                        .font(UITheme.body(12))
                        .foregroundStyle(UITheme.parchment)
                        .lineLimit(2)
                }
                Spacer()
                Image(systemName: hero.ability.displaySymbol ?? BattleStyle.abilitySymbol(hero.ability.kind))
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(UITheme.coin)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(UITheme.woodRim))
                    .overlay(Circle().stroke(UITheme.coin.opacity(0.7), lineWidth: 2))
            }
            .padding(10)
            .woodCard(highlight: UITheme.coin)

            HStack {
                Text("Fertigkeiten")
                    .font(UITheme.display(19))
                    .foregroundStyle(UITheme.cream)
                Spacer()
                Text("Jede Stufe macht \(hero.name) stärker")
                    .font(UITheme.body(11))
                    .foregroundStyle(UITheme.parchment)
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 9) {
                    ForEach(hero.skills, id: \.id) { skill in
                        HeroSkillCard(
                            skill: skill,
                            level: flow.heroSkillLevel(skill.id, for: hero.id),
                            cost: flow.heroSkillCost(skill.id, for: hero.id),
                            points: flow.masteryPoints
                        ) {
                            _ = flow.upgradeHeroSkill(skill.id, for: hero.id)
                        }
                    }
                }
                .padding(.bottom, 5)
            }
            .accessibilityIdentifier("hero.skills")
        }
    }
}

private struct HeroRosterCard: View {
    let hero: HeroDefinition
    let selected: Bool
    let unlocked: Bool
    let totalStars: Int
    let action: () -> Void

    private var abilityName: String {
        hero.ability.displayName ?? BattleTexts.ability(hero.ability.kind)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    PortraitView(portrait: AvatarPortraits.resolve(hero.portrait, race: hero.race),
                                 size: 82, selected: selected)
                    if !unlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(UITheme.cream)
                            .frame(width: 27, height: 27)
                            .background(Circle().fill(UITheme.outline))
                            .overlay(Circle().stroke(UITheme.coin, lineWidth: 1.5))
                            .offset(x: 4, y: -3)
                    } else if selected {
                        Text("AKTIV")
                            .font(UITheme.bodyHeavy(9))
                            .tracking(0.7)
                            .foregroundStyle(UITheme.outline)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(UITheme.coin))
                            .offset(x: 8, y: -3)
                    }
                }
                VStack(spacing: 1) {
                    Text(hero.name)
                        .font(UITheme.display(19))
                        .foregroundStyle(selected ? UITheme.coin : UITheme.cream)
                    Text(hero.title)
                        .font(UITheme.bodyHeavy(11))
                        .foregroundStyle(UITheme.parchment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Text(abilityName)
                    .font(UITheme.display(12))
                    .foregroundStyle(UITheme.coin)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .accessibilityIdentifier("hero.card.\\(hero.id.rawValue).ability")
                Text(unlocked ? hero.role : "Noch \\(max(0, hero.unlockStars - totalStars)) ★ bis frei")
                    .font(UITheme.body(10))
                    .foregroundStyle(unlocked ? UITheme.fresh : UITheme.coin)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(unlocked ? (selected ? "Ausgewählt" : "Held wählen") : "Gesperrt")
                    .font(UITheme.bodyHeavy(10))
                    .foregroundStyle(selected ? UITheme.coin : UITheme.parchment.opacity(0.85))
            }
            .frame(maxWidth: .infinity, minHeight: 150)
            .padding(9)
            .woodCard(highlight: selected ? UITheme.coin : nil)
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .accessibilityLabel("\(hero.name), \(hero.title), \(abilityName), " + (unlocked ? "freigeschaltet" : "gesperrt ab \(hero.unlockStars) Sternen"))
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("hero.card.\(hero.id.rawValue)")
    }
}

private struct HeroSkillCard: View {
    let skill: HeroSkill
    let level: Int
    let cost: Int?
    let points: Int
    let upgrade: () -> Void

    private var affordable: Bool { cost.map { points >= $0 } ?? false }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(skill.name)
                    .font(UITheme.display(18))
                    .foregroundStyle(UITheme.cream)
                Spacer()
                Text(AvatarTexts.heroLevel(level))
                    .font(UITheme.bodyHeavy(12))
                    .foregroundStyle(UITheme.coin)
                    .accessibilityIdentifier("hero.skill.\(skill.id).level")
            }
            Text(skill.description)
                .font(UITheme.body(12))
                .foregroundStyle(UITheme.parchment)
                .lineLimit(2)
            HStack(spacing: 4) {
                ForEach(1...skill.maxLevel, id: \.self) { step in
                    Capsule()
                        .fill(step <= level ? UITheme.goldFace : UITheme.woodRim)
                        .frame(height: 7)
                        .overlay(Capsule().stroke(UITheme.outline.opacity(0.7), lineWidth: 1))
                }
            }
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(AvatarTexts.skillEffect(skill, level: level))
                        .font(UITheme.bodyHeavy(12))
                        .foregroundStyle(UITheme.fresh)
                    if let cost {
                        Text("\(AvatarTexts.skillNext) · \(AvatarTexts.skillEffect(skill, level: level + 1))")
                            .font(UITheme.body(10))
                            .foregroundStyle(UITheme.parchment)
                    } else {
                        Text(AvatarTexts.skillMax)
                            .font(UITheme.bodyHeavy(10))
                            .foregroundStyle(UITheme.coin)
                    }
                }
                Spacer()
                if let cost {
                    Button(action: upgrade) {
                        Label(AvatarTexts.skillUpgradeCost(cost), systemImage: "arrow.up.circle.fill")
                    }
                    .buttonStyle(ChunkyButtonStyle(kind: affordable ? .gold : .wood, height: 38, fontSize: 13))
                    .disabled(!affordable)
                    .accessibilityIdentifier("hero.skill.\(skill.id).upgrade")
                }
            }
        }
        .padding(10)
        .woodCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("hero.skill.\(skill.id)")
    }
}
