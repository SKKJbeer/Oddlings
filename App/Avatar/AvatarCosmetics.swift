import OddlingsCore
import SwiftUI

enum AvatarCosmeticSlot: String, CaseIterable, Identifiable {
    case hair, headwear, armor, emblem, background
    var id: String { rawValue }
    var title: String {
        switch self {
        case .hair: "Frisur & Bart"
        case .headwear: "Kopfschmuck"
        case .armor: "Rüstung"
        case .emblem: "Wappen"
        case .background: "Hintergrund"
        }
    }
    var symbol: String {
        switch self {
        case .hair: "scissors"
        case .headwear: "crown"
        case .armor: "shield.lefthalf.filled"
        case .emblem: "seal"
        case .background: "mountain.2"
        }
    }
}

struct AvatarCosmetic: Identifiable {
    let id: String
    let race: Race
    let slot: AvatarCosmeticSlot
    let title: String
    let symbol: String
    let unlockStars: Int
}

enum AvatarCosmetics {
    static func symbol(for id: String?) -> String? {
        guard let id else { return nil }
        return switch id {
        case "copper-braid", "silver-fall": "scissors"
        case "rune-beard", "moon-braid": "sparkles"
        case "iron-circlet", "leaf-circlet": "crown"
        case "mountain-helm": "shield.fill"
        case "ranger-hood": "leaf.fill"
        case "forge-armor", "grove-mantle": "shield.lefthalf.filled"
        case "clan-rune", "moon-sigil": "seal.fill"
        case "deep-hall", "moon-grove": "moon.stars.fill"
        default: nil
        }
    }

    static func forRace(_ race: Race) -> [AvatarCosmetic] {
        switch race {
        case .dwarves:
            [
                .init(id: "copper-braid", race: race, slot: .hair, title: "Kupferzopf", symbol: "scissors", unlockStars: 0),
                .init(id: "rune-beard", race: race, slot: .hair, title: "Runenbart", symbol: "sparkles", unlockStars: 3),
                .init(id: "iron-circlet", race: race, slot: .headwear, title: "Eisenreif", symbol: "crown", unlockStars: 2),
                .init(id: "mountain-helm", race: race, slot: .headwear, title: "Berghelm", symbol: "helmet", unlockStars: 6),
                .init(id: "forge-armor", race: race, slot: .armor, title: "Schmiedeharnisch", symbol: "shield.lefthalf.filled", unlockStars: 3),
                .init(id: "clan-rune", race: race, slot: .emblem, title: "Clanrune", symbol: "seal", unlockStars: 1),
                .init(id: "deep-hall", race: race, slot: .background, title: "Tiefenhalle", symbol: "mountain.2", unlockStars: 5)
            ]
        case .elves:
            [
                .init(id: "silver-fall", race: race, slot: .hair, title: "Silberfall", symbol: "scissors", unlockStars: 0),
                .init(id: "moon-braid", race: race, slot: .hair, title: "Mondzopf", symbol: "sparkles", unlockStars: 3),
                .init(id: "leaf-circlet", race: race, slot: .headwear, title: "Blattreif", symbol: "crown", unlockStars: 2),
                .init(id: "ranger-hood", race: race, slot: .headwear, title: "Waldläuferkapuze", symbol: "hood.cloak", unlockStars: 6),
                .init(id: "grove-mantle", race: race, slot: .armor, title: "Hainmantel", symbol: "shield.lefthalf.filled", unlockStars: 3),
                .init(id: "moon-sigil", race: race, slot: .emblem, title: "Mondsiegel", symbol: "seal", unlockStars: 1),
                .init(id: "moon-grove", race: race, slot: .background, title: "Mondhain", symbol: "moon.stars", unlockStars: 5)
            ]
        }
    }
}
