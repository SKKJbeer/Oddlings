import Testing
@testable import OddlingsCore

/// Wellenbogen (A-6, D-233): Rollen stehen in jeder Mission, Prüfung beim Laden.
@Suite("Wellenrollen")
struct WaveRoleTests {
    static let missions = ["mvp-mission-01", "mission-02", "mission-03", "mission-04", "mission-05a",
                           "mission-05b", "mission-06a", "mission-06b", "mission-07"]

    @Test("Jede Mission der Region hat einen Bogen: Einführung, genau eine Spitze, Finale", arguments: missions)
    func everyMissionHasAnArc(_ name: String) throws {
        let config = try BalanceConfig.bundledMission(named: name)
        let roles = config.waves.map(\.role)
        #expect(roles.allSatisfy { $0 != nil })
        #expect(roles.first == .intro)
        #expect(roles.last == .finale)
        #expect(roles.filter { $0 == .peak }.count == 1)
    }

    private func config(_ roles: [WaveRole?]) -> BalanceConfig {
        var config = TestConfig.make()
        let wave = config.waves[0]
        config.waves = roles.map { WaveConfig(hpScale: wave.hpScale, groups: wave.groups, role: $0) }
        return config
    }

    private func rules(_ roles: [WaveRole?]) -> [ConfigIssue.Rule] { config(roles).issues().map(\.rule) }

    @Test("Ohne Rollen bleibt alles gültig, ein vollständiger Bogen auch")
    func validArcs() {
        #expect(rules([nil, nil, nil]).isEmpty)
        #expect(rules([.intro, .probe, .breather, .peak, .finale]).isEmpty)
    }

    @Test("Halbe Rollen, falscher Platz und zwei oder keine Spitze werden abgewiesen")
    func brokenArcs() {
        #expect(rules([.intro, nil, .peak, .finale]).contains(.rolesIncomplete))
        #expect(rules([.probe, .peak, .finale]).contains(.roleOutOfPlace))
        #expect(rules([.intro, .peak, .probe]).contains(.roleOutOfPlace))
        #expect(rules([.intro, .finale, .peak, .finale]).contains(.roleOutOfPlace))
        #expect(rules([.intro, .peak, .peak, .finale]).contains(.needsOnePeak))
        #expect(rules([.intro, .probe, .finale]).contains(.needsOnePeak))
    }
}
