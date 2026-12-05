import OddlingsCore
import XCTest
@testable import Oddlings

/// Porträts und Namensvorschläge des Avatar-Aufbaus (R-5).
final class AvatarCatalogTests: XCTestCase {
    func testEveryRaceHasFivePortraitsWithValidIDs() {
        for race in Race.allCases {
            let portraits = AvatarPortraits.of(race)
            XCTAssertEqual(portraits.count, 5, "\(race)")
            for portrait in portraits {
                XCTAssertTrue(Avatar.isValidPortrait(portrait.id), portrait.id)
                XCTAssertEqual(portrait.race, race)
            }
        }
        let ids = AvatarPortraits.all.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "Kennungen sind eindeutig")
    }

    /// Asset-Catalog-Porträts werden direkt geladen; der eingebettete Pilot-Fallback
    /// darf die Qualität der eigentlichen Heldenbilder nicht verdecken.
    @MainActor
    func testEveryPortraitIsPaintedAndSquare() throws {
        for portrait in AvatarPortraits.all {
            let picture = try XCTUnwrap(UITheme.image(portrait.imageName), "Asset-Catalog-Bild fehlt: " + portrait.imageName)
            let pixels = CGSize(width: picture.size.width * picture.scale, height: picture.size.height * picture.scale)
            XCTAssertEqual(pixels.width, pixels.height, portrait.imageName)
            XCTAssertGreaterThanOrEqual(pixels.width, 192, portrait.imageName)
        }
    }

    func testEveryFixedHeroMapsToExactlyOneCatalogPortrait() {
        let heroPortraitIDs = HeroID.allCases.map { $0.portrait }
        let catalogPortraitIDs = AvatarPortraits.all.map { $0.id }
        XCTAssertEqual(heroPortraitIDs.count, 10)
        XCTAssertEqual(Set(heroPortraitIDs), Set(catalogPortraitIDs))
        XCTAssertEqual(Set(catalogPortraitIDs).count, catalogPortraitIDs.count)
    }

    func testUnknownOrForeignPortraitFallsBackToTheFirstOfTheRace() {
        XCTAssertEqual(AvatarPortraits.resolve("elf-3", race: .elves).id, "elf-3")
        XCTAssertEqual(AvatarPortraits.resolve("elf-9", race: .elves).id, AvatarPortraits.of(.elves)[0].id)
        XCTAssertEqual(AvatarPortraits.resolve("elf-2", race: .dwarves).id, AvatarPortraits.of(.dwarves)[0].id,
                       "kein Elfenbild für einen Zwerg")
    }

    /// Alte Speicherdaten mit frei eingegebenen Namen werden auf feste
    /// Heldenidentitäten normalisiert; Name und Porträt lassen sich nicht mehr
    /// unabhängig voneinander kombinieren.
    func testLegacyAvatarDataResolvesToFixedHeroIdentity() throws {
        let thora = try XCTUnwrap(Avatar(race: .dwarves, name: "Eigener Name", portrait: "dwarf-2"))
        XCTAssertEqual(thora.heroID, .thora)
        XCTAssertEqual(thora.name, "Thora")
        XCTAssertEqual(thora.portrait, "dwarf-2")

        let faelan = try XCTUnwrap(Avatar(race: .elves, name: "Irgendwer", portrait: "elf-2"))
        XCTAssertEqual(faelan.heroID, .faelan)
        XCTAssertEqual(faelan.name, "Faelan")
        XCTAssertEqual(faelan.race, .elves)
        XCTAssertEqual(HeroID.legacy(race: .dwarves, portrait: nil), .brokk)
    }}
