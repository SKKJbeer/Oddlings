import OddlingsCore
import SwiftUI

/// Avatar-Menü (R-6, r-6-avatarrang.md): links der Charakter mit Rang und
/// Fortschritt, rechts seine Abschnitte als Reiter: Talente (R-6) und
/// Ausrüstung (R-7a) und Schmiede (R-7b). Ein weiterer Abschnitt ist ein weiterer Reiter.
struct AvatarScreen: View {
    let flow: AppFlow
    @State private var section: AppFlow.AvatarSection

    init(flow: AppFlow) {
        self.flow = flow
        _section = State(initialValue: flow.avatarSection)
    }

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .top, spacing: 20) {
                if let avatar = flow.avatar {
                    character(avatar)
                        .frame(width: min(240, geometry.size.width * 0.3))
                    VStack(alignment: .leading, spacing: 8) {
                        tabs
                        switch section {
                        case .appearance: AppearancePanel(flow: flow)
                        case .talents: talents
                        case .equipment: EquipmentPanel(flow: flow)
                        case .forge: ForgePanel(flow: flow)
                        }
                    }
                    .woodPanel(padding: 14)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
        }
        .background(PaintedBackdrop())
        .statusBarHidden()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("avatar.screen")
    }

    private func character(_ avatar: Avatar) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { flow.closeAvatar() } label: {
                RingButtonFace(highlighted: false, tint: UITheme.woodRim, size: 44) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(UITheme.cream)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AvatarTexts.back)
            .accessibilityIdentifier("avatar.back")
            PortraitView(portrait: AvatarPortraits.resolve(avatar.portrait, race: avatar.race), size: 112, appearance: avatar.appearance)
                .overlay(alignment: .bottomTrailing) { RankMark(rank: flow.rank, size: 44) }
                .frame(maxWidth: .infinity)
            Text(avatar.name)
                .font(UITheme.display(28))
                .foregroundStyle(UITheme.cream)
                .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
            Text("\(CampaignTexts.race(avatar.race)) · \(AvatarTexts.rank(flow.rank))")
                .font(UITheme.bodyHeavy(15))
                .foregroundStyle(UITheme.coin)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("avatar.rank")
            RankProgress(stars: flow.progress.totalStars, from: flow.rankFloorStars, to: flow.nextRankStars)
            Text(AvatarTexts.progress(stars: flow.progress.totalStars, next: flow.nextRankStars, rank: flow.rank))
                .font(UITheme.body(13))
                .foregroundStyle(UITheme.parchment)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("avatar.progress")
        }
    }

    private var tabs: some View {
        HStack(spacing: 18) {
            tab(AvatarTexts.appearance, .appearance, id: "avatar.tab.appearance")
            tab(AvatarTexts.talents, .talents, id: "avatar.tab.talents")
            tab(AvatarTexts.equipment, .equipment, id: "avatar.tab.equipment")
            if flow.hasForge { tab(AvatarTexts.forge, .forge, id: "avatar.tab.forge") }
            Spacer(minLength: 0)
        }
    }

    private func tab(_ title: String, _ target: AppFlow.AvatarSection, id: String) -> some View {
        let active = section == target
        return Button { section = target } label: {
            Text(title)
                .font(UITheme.display(24))
                .foregroundStyle(active ? UITheme.coin : UITheme.parchment.opacity(0.7))
                .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
                .padding(.bottom, 2)
                .overlay(alignment: .bottom) {
                    Capsule().fill(active ? UITheme.coin : .clear).frame(height: 3).offset(y: 3)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(id)
    }

    private var talents: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Spacer(minLength: 8)
                Text(AvatarTexts.switchHint)
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .multilineTextAlignment(.trailing)
            }
            // Vier Reihen passen auf ein großes Telefon; auf dem kleinsten rollt
            // die Spalte, statt die Karten unlesbar klein zu machen.
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(flow.talentRows.enumerated()), id: \.offset) { index, row in
                        TalentRowView(row: row, index: index, unlocked: index < flow.unlockedTalentRows,
                                      chosen: index < flow.talents.count ? flow.talents[index] : nil) { side in
                            flow.chooseTalent(row: index, side: side)
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }
}

/// Rein kosmetische Porträtwahl. Das Volk bleibt gesetzt; nur die Identität
/// innerhalb des Volks wechselt. Besitz-/Unlock-System folgt als separates Paket.
private struct AppearancePanel: View {
    let flow: AppFlow

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text(AvatarTexts.appearanceHint)
                    .font(UITheme.body(13))
                    .foregroundStyle(UITheme.parchment)
                    .fixedSize(horizontal: false, vertical: true)
                if let avatar = flow.avatar {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Held auswählen")
                            .font(UITheme.display(20))
                            .foregroundStyle(UITheme.coin)
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(AvatarPortraits.of(avatar.race)) { portrait in
                                let selected = avatar.portrait == portrait.id
                                Button {
                                    flow.choosePortrait(portrait.id)
                                } label: {
                                    VStack(spacing: 8) {
                                        PortraitView(portrait: portrait, size: 72, selected: selected)
                                        Text(AvatarTexts.portraitName(portrait.id))
                                            .font(UITheme.bodyHeavy(12))
                                            .foregroundStyle(selected ? UITheme.coin : UITheme.cream)
                                            .multilineTextAlignment(.center)
                                            .lineLimit(2)
                                            .frame(maxWidth: .infinity)
                                    }
                                    .padding(7)
                                    .woodCard(highlight: selected ? UITheme.coin : nil)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(AvatarTexts.portraitName(portrait.id))
                                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                                .accessibilityIdentifier("appearance.portrait.\(portrait.id)")
                            }
                        }
                    }
                    Divider().overlay(UITheme.woodRim)
                    HStack(alignment: .firstTextBaseline) {
                        Text("Garderobe")
                            .font(UITheme.display(22))
                            .foregroundStyle(UITheme.coin)
                        Spacer()
                        Text("\(flow.progress.totalStars) ★")
                            .font(UITheme.bodyHeavy(13))
                            .foregroundStyle(UITheme.parchment)
                    }
                    Text("Verdiene neue Looks durch Missionserfolge. Kosmetik verändert keine Kampfwerte.")
                        .font(UITheme.body(12))
                        .foregroundStyle(UITheme.parchment)
                    ForEach(AvatarCosmeticSlot.allCases) { slot in
                        cosmeticRow(slot)
                    }
                }
            }
            .padding(.bottom, 10)
        }
        .accessibilityIdentifier("avatar.appearance")
    }

    private func cosmeticRow(_ slot: AvatarCosmeticSlot) -> some View {
        let items = flow.cosmeticItems.filter { $0.slot == slot }
        let equipped = flow.equippedCosmetic(in: slot)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: slot.symbol)
                    .foregroundStyle(UITheme.coin)
                Text(slot.title)
                    .font(UITheme.bodyHeavy(14))
                    .foregroundStyle(UITheme.cream)
                Spacer()
                Button("Zurücksetzen") { flow.clearCosmetic(slot) }
                    .font(UITheme.body(11))
                    .foregroundStyle(UITheme.parchment)
                    .disabled(equipped == nil)
                    .accessibilityIdentifier("appearance.reset.\(slot.rawValue)")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(items) { item in
                        let unlocked = flow.isCosmeticUnlocked(item)
                        let selected = equipped == item.id
                        Button {
                            if unlocked { flow.equipCosmetic(item.id, in: slot) }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: unlocked ? item.symbol : "lock.fill")
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundStyle(selected ? UITheme.outline : UITheme.coin)
                                Text(item.title)
                                    .font(UITheme.bodyHeavy(11))
                                    .foregroundStyle(selected ? UITheme.outline : UITheme.cream)
                                    .lineLimit(1)
                                Text(unlocked ? (selected ? "Angelegt" : "Erhalten") : "Ab \(item.unlockStars) ★")
                                    .font(UITheme.body(10))
                                    .foregroundStyle(selected ? UITheme.outline : UITheme.parchment)
                            }
                            .frame(width: 104, height: 66)
                            .padding(5)
                            .background(RoundedRectangle(cornerRadius: 9)
                                .fill(selected ? UITheme.coin : UITheme.woodRim.opacity(unlocked ? 0.55 : 0.25)))
                            .overlay(RoundedRectangle(cornerRadius: 9)
                                .stroke(selected ? UITheme.outline : UITheme.woodRim, lineWidth: 1))
                            .opacity(unlocked ? 1 : 0.55)
                        }
                        .buttonStyle(.plain)
                        .disabled(!unlocked)
                        .accessibilityIdentifier("appearance.cosmetic.\(item.id)")
                        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                    }
                }
            }
        }
    }
}

/// Drei Plätze mit ihren Stücken (R-7a). Noch nicht erhaltene Stücke stehen
/// gesperrt da und sagen, woher sie kommen: Der Spieler weiß, worauf er hinspielt.
private struct EquipmentPanel: View {
    let flow: AppFlow

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Spacer(minLength: 8)
                Text(AvatarTexts.equipHint)
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .multilineTextAlignment(.trailing)
            }
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(EquipmentSlot.allCases, id: \.self) { slot in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(AvatarTexts.slot(slot).uppercased()) · \(AvatarTexts.slotRole(slot))")
                                .font(UITheme.bodyHeavy(12))
                                .tracking(1.5)
                                .foregroundStyle(UITheme.coin)
                                .accessibilityIdentifier("equip.slot.\(slot.rawValue)")
                            HStack(spacing: 10) {
                                ForEach(flow.equipment?.pieces(in: slot) ?? [], id: \.id) { piece in
                                    card(piece)
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }

    private func card(_ base: EquipmentPiece) -> some View {
        // Der Bonus der geschmiedeten Stufe, nicht der von Stufe I (R-7b).
        let piece = base.at(level: flow.level(of: base.id))
        let owned = flow.owns(piece.id)
        let equipped = flow.isEquipped(piece.id)
        return Button { flow.equip(equipped ? nil : piece.id, in: piece.slot) } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if !owned { Image(systemName: "lock.fill").font(.system(size: 13, weight: .bold)) }
                    Text(AvatarTexts.piece(piece.id))
                        .font(UITheme.display(19))
                }
                .foregroundStyle(UITheme.cream)
                Text(owned ? AvatarTexts.bonus(piece) : AvatarTexts.locked(piece.source))
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .woodCard(highlight: equipped ? UITheme.coin : nil)
            .opacity(owned ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!owned)
        .accessibilityLabel(owned ? "\(AvatarTexts.piece(piece.id)). \(AvatarTexts.bonus(piece))"
                                  : "\(AvatarTexts.piece(piece.id)). \(AvatarTexts.locked(piece.source))")
        .accessibilityAddTraits(equipped ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("equip.\(piece.id)")
    }
}

/// Schmiede (R-7b): Erz oben, darunter jedes erhaltene Stück mit Stufe, Bonus
/// jetzt und nach der nächsten Stufe. Der Knopf zeigt den Preis und ist gesperrt,
/// wenn das Erz nicht reicht; die Rechnung macht der Kern, nicht die Ansicht.
private struct ForgePanel: View {
    let flow: AppFlow

    var body: some View {
        let owned = flow.equipment?.pieces.filter { flow.owns($0.id) } ?? []
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Label(AvatarTexts.ore(flow.ore), systemImage: "hammer.fill")
                    .font(UITheme.display(22))
                    .foregroundStyle(UITheme.coin)
                    .shadow(color: UITheme.outline, radius: 0, x: 0, y: 2)
                    // Sonst liest VoiceOver das Hammerbild als „Kompilieren“ vor.
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(AvatarTexts.ore(flow.ore))
                    .accessibilityIdentifier("forge.ore")
                Spacer(minLength: 8)
                Text(AvatarTexts.forgeHint)
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if owned.isEmpty {
                Text(AvatarTexts.forgeEmpty)
                    .font(UITheme.body(14))
                    .foregroundStyle(UITheme.parchment)
                    .accessibilityIdentifier("forge.empty")
            }
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(owned, id: \.id) { piece in row(piece) }
                }
                .padding(.bottom, 8)
            }
        }
    }

    private func row(_ piece: EquipmentPiece) -> some View {
        let level = flow.level(of: piece.id)
        let cost = flow.upgradeCost(of: piece.id)
        let affordable = cost.map { $0 <= flow.ore } ?? false
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(AvatarTexts.piece(piece.id))
                        .font(UITheme.display(19))
                        .foregroundStyle(UITheme.cream)
                    Text(AvatarTexts.level(level))
                        .font(UITheme.bodyHeavy(13))
                        .foregroundStyle(UITheme.coin)
                        .accessibilityIdentifier("forge.\(piece.id).level")
                }
                Text(AvatarTexts.bonus(piece.at(level: level)))
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if cost != nil {
                    Text(AvatarTexts.nextLevel(piece.at(level: level + 1)))
                        .font(UITheme.body(12))
                        .foregroundStyle(UITheme.parchment.opacity(0.8))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let cost {
                Button(AvatarTexts.forgeAction(level: level + 1, cost: cost)) { flow.forge(piece.id) }
                    .buttonStyle(ChunkyButtonStyle(kind: affordable ? .gold : .wood, height: 44, fontSize: 15,
                                                   minWidth: 150))
                    .disabled(!affordable)
                    .accessibilityIdentifier("forge.\(piece.id)")
            } else {
                Text(AvatarTexts.maxLevel)
                    .font(UITheme.bodyHeavy(14))
                    .foregroundStyle(UITheme.coin)
                    .frame(minWidth: 150)
                    .accessibilityIdentifier("forge.\(piece.id).max")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .woodCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("forge.row.\(piece.id)")
    }
}

/// Sternbalken vom Beginn des Rangs bis zum nächsten. Auf dem höchsten Rang voll.
private struct RankProgress: View {
    let stars: Int
    let from: Int
    let to: Int?

    var body: some View {
        let share = to.map { $0 > from ? Double(stars - from) / Double($0 - from) : 1 } ?? 1
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(UITheme.outline.opacity(0.7))
                Capsule().fill(UITheme.goldFace)
                    .frame(width: max(0, min(1, share)) * geometry.size.width)
                Capsule().strokeBorder(UITheme.outline, lineWidth: UITheme.line)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }
}

private struct TalentRowView: View {
    let row: TalentRow
    let index: Int
    let unlocked: Bool
    let chosen: TalentSide?
    let choose: (TalentSide) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(AvatarTexts.row(row.id).uppercased())
                    .font(UITheme.bodyHeavy(12))
                    .tracking(1.5)
                    .foregroundStyle(UITheme.coin)
                if !unlocked {
                    Label(AvatarTexts.locked(rank: index + 2), systemImage: "lock.fill")
                        .font(UITheme.bodyHeavy(12))
                        .foregroundStyle(UITheme.parchment)
                        .accessibilityIdentifier("talent.\(index).locked")
                }
            }
            HStack(spacing: 10) {
                ForEach(TalentSide.allCases, id: \.self) { side in
                    card(side)
                }
            }
        }
        .opacity(unlocked ? 1 : 0.55)
    }

    private func card(_ side: TalentSide) -> some View {
        let option = row[side]
        let selected = unlocked && chosen == side
        return Button { choose(side) } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(AvatarTexts.option(option.id))
                    .font(UITheme.display(19))
                    .foregroundStyle(UITheme.cream)
                Text(AvatarTexts.effect(option))
                    .font(UITheme.body(12))
                    .foregroundStyle(UITheme.parchment)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            .woodCard(highlight: selected ? UITheme.coin : nil)
        }
        .buttonStyle(.plain)
        // Der Knopf selbst bleibt das Bedienelement: Ein eigenes
        // `accessibilityElement` darüber verlöre, dass er gesperrt ist.
        .disabled(!unlocked)
        .accessibilityLabel("\(AvatarTexts.option(option.id)). \(AvatarTexts.effect(option))")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("talent.\(index).\(side.rawValue)")
    }
}
