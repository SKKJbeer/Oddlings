import XCTest
@testable import Oddlings

/// Leistungsprobe des CI-Probelaufs (D-516): die Anlaufzeit zählt nicht mit,
/// auch nicht über ein einzelnes langes erstes Bild.
@MainActor
final class FxProbeTests: XCTestCase {
    private let frame = 1.0 / 60

    func testALongFirstFrameStaysInTheWarmup() {
        // Seit iOS 27 dauerte das erste Bild im Simulator 6 bis 24 s (Vorladen)
        // und lief bis D-516 als „längstes Bild“ in die Messung.
        let probe = FxProbe(mission: "test", seconds: 100)
        probe.add(10.4, previous: FrameProfile.Frame(), wave: 0)
        for _ in 0..<600 { probe.add(frame, previous: FrameProfile.Frame(), wave: 1) }
        XCTAssertEqual(probe.stats.frames, 600)
        XCTAssertEqual(probe.stats.worstMS, frame * 1000, accuracy: 0.001)
        XCTAssertTrue(probe.hitches.isEmpty)
        XCTAssertEqual(probe.stats.averageFPS, 60, accuracy: 0.01)
    }

    func testFramesAfterTheWarmupCountIncludingLongOnes() {
        let probe = FxProbe(mission: "test", seconds: 100)
        probe.add(FxProbe.warmup, previous: FrameProfile.Frame(), wave: 0)
        XCTAssertEqual(probe.stats.frames, 0)
        probe.add(0.5, previous: FrameProfile.Frame(), wave: 1)
        XCTAssertEqual(probe.stats.frames, 1)
        XCTAssertEqual(probe.stats.worstMS, 500, accuracy: 0.001)
        XCTAssertEqual(probe.hitches.count, 1)
    }
}
