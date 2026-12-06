import OddlingsCore
import XCTest
@testable import Oddlings

/// Reine Rechnungen der Effekte (docs/konzepte/fx-01-bewegung-und-effekte.md):
/// Kurven, Laufhaltung, Blitz, Wurfbahn, Wackeln, Lebensbalken, Messung.
@MainActor
final class FxMathTests: XCTestCase {
    private let curves: [(String, (Double) -> Double)] = [
        ("linear", Ease.linear), ("quadIn", Ease.quadIn), ("quadOut", Ease.quadOut),
        ("cubicOut", Ease.cubicOut), ("sineInOut", Ease.sineInOut), ("backIn", Ease.backIn),
        ("backOut", Ease.backOut), ("elasticOut", Ease.elasticOut),
    ]

    func testCurvesStartAtZeroAndEndAtOne() {
        for (name, curve) in curves {
            XCTAssertEqual(curve(0), 0, accuracy: 1e-9, name)
            XCTAssertEqual(curve(1), 1, accuracy: 1e-9, name)
            // Außerhalb von 0…1 wird geklemmt, kein Ausreißer bei zu langer Bildzeit.
            XCTAssertEqual(curve(1.5), curve(1), accuracy: 1e-9, name)
            XCTAssertEqual(curve(-0.5), curve(0), accuracy: 1e-9, name)
        }
    }

    /// Überschwingen ist gewollt, aber nur bei den federnden Kurven.
    func testOnlySpringyCurvesOvershoot() {
        let samples = stride(from: 0.0, through: 1.0, by: 0.01)
        XCTAssertGreaterThan(samples.map(Ease.backOut).max() ?? 0, 1.05)
        XCTAssertGreaterThan(samples.map(Ease.elasticOut).max() ?? 0, 1.05)
        XCTAssertLessThan(samples.map(Ease.backIn).min() ?? 0, -0.05)
        for (name, curve) in curves where ["linear", "quadIn", "quadOut", "cubicOut", "sineInOut"].contains(name) {
            for t in samples { XCTAssertTrue((-1e-9...1 + 1e-9).contains(curve(t)), "\(name) bei \(t)") }
        }
    }

    func testPoseRepeatsAfterTwoStepsAndHopAfterOne() {
        for kind in EnemyKind.allCases {
            let gait = FxStyle.gait(kind)
            for distance in stride(from: 0.0, through: 3.0, by: 0.13) {
                let pose = FxMath.pose(distance: distance, phase: 0.3, gait: gait)
                let twoSteps = FxMath.pose(distance: distance + 2 * gait.stride, phase: 0.3, gait: gait)
                let oneStep = FxMath.pose(distance: distance + gait.stride, phase: 0.3, gait: gait)
                XCTAssertEqual(pose.tilt, twoSteps.tilt, accuracy: 1e-9, "\(kind)")
                XCTAssertEqual(pose.lift, oneStep.lift, accuracy: 1e-9, "\(kind)")
                XCTAssertEqual(pose.scaleY, oneStep.scaleY, accuracy: 1e-9, "\(kind)")
            }
        }
    }

    /// Beim Aufsetzen am Boden und am stärksten gestaucht, in der Luft gestreckt.
    func testPoseSquashesOnContactAndStaysWithinBounds() {
        for kind in EnemyKind.allCases {
            let gait = FxStyle.gait(kind)
            let contact = FxMath.pose(distance: 0, phase: 0, gait: gait)
            XCTAssertEqual(contact.lift, 0, accuracy: 1e-9)
            XCTAssertEqual(contact.scaleY, 1 - gait.squash, accuracy: 1e-9)
            XCTAssertGreaterThan(contact.scaleX, 1)
            let top = FxMath.pose(distance: gait.stride / 2, phase: 0, gait: gait)
            XCTAssertEqual(top.lift, gait.hop, accuracy: 1e-9)
            XCTAssertGreaterThan(top.scaleY, 1)
            XCTAssertLessThan(top.shadow, 1)
            for distance in stride(from: 0.0, through: 5.0, by: 0.017) {
                let pose = FxMath.pose(distance: distance, phase: 0, gait: gait)
                XCTAssertTrue((0...gait.hop + 1e-9).contains(pose.lift))
                XCTAssertTrue((1 - gait.squash - 1e-9...1 + gait.squash).contains(pose.scaleY))
                XCTAssertLessThanOrEqual(abs(pose.tilt), gait.sway + gait.lean + 1e-9)
                XCTAssertTrue((0.7 - 1e-9...1).contains(pose.shadow))
            }
        }
    }

    /// Eine Welle hüpft nicht im Gleichschritt.
    func testPhasesOfNeighbouringIDsDiffer() {
        let phases = (1...40).map(FxMath.phase(forID:))
        XCTAssertTrue(phases.allSatisfy { (0..<1).contains($0) })
        for (a, b) in zip(phases, phases.dropFirst()) { XCTAssertGreaterThan(abs(a - b), 0.2) }
    }

    func testBoltStartsAndEndsExactlyOnTargets() {
        var random = FxRandom(seed: 7)
        let a = Vec(x: 10, y: 20), b = Vec(x: 110, y: -30)
        let points = FxMath.boltPoints(from: a, to: b, segments: 7, jitter: 0.16, using: &random)
        XCTAssertEqual(points.count, 8)
        XCTAssertEqual(points.first, a)
        XCTAssertEqual(points.last, b)
        let length = (b - a).length
        let direction = (b - a) * (1 / length)
        for point in points {
            // Abstand zur Geraden: Kreuzprodukt mit der Einheitsrichtung.
            let offset = abs((point - a).x * direction.y - (point - a).y * direction.x)
            XCTAssertLessThanOrEqual(offset, 0.16 * length + 1e-9)
        }
        XCTAssertGreaterThan(points.dropFirst().dropLast().map { abs(($0 - a).x * direction.y - ($0 - a).y * direction.x) }.max() ?? 0, 0)
    }

    func testSameSeedSameBolt() {
        var first = FxRandom(seed: 3), second = FxRandom(seed: 3)
        let a = FxMath.boltPoints(from: .zero, to: Vec(x: 50, y: 0), segments: 5, jitter: 0.2, using: &first)
        let b = FxMath.boltPoints(from: .zero, to: Vec(x: 50, y: 0), segments: 5, jitter: 0.2, using: &second)
        XCTAssertEqual(a, b)
    }

    func testArrowArcLandsOnTargetAndPeaksInTheMiddle() {
        let a = Vec(x: 0, y: 0), b = Vec(x: 100, y: 0)
        XCTAssertEqual(FxMath.arc(from: a, to: b, height: 12, at: 0).point, a)
        let end = FxMath.arc(from: a, to: b, height: 12, at: 1)
        XCTAssertEqual(end.point.x, 100, accuracy: 1e-9)
        XCTAssertEqual(end.point.y, 0, accuracy: 1e-9)
        XCTAssertEqual(FxMath.arc(from: a, to: b, height: 12, at: 0.5).point.y, 12, accuracy: 1e-9)
        // Steigt am Anfang, fällt am Ende: Die Pfeilspitze zeigt erst hoch, dann runter.
        XCTAssertGreaterThan(FxMath.arc(from: a, to: b, height: 12, at: 0).angle, 0)
        XCTAssertLessThan(end.angle, 0)
    }

    func testShakeIsBoundedAndSilentWithoutTrauma() {
        XCTAssertEqual(FxMath.shake(trauma: 0, time: 1.23, amplitude: 5), .zero)
        for time in stride(from: 0.0, through: 2.0, by: 0.01) {
            let offset = FxMath.shake(trauma: 0.5, time: time, amplitude: 4)
            XCTAssertLessThanOrEqual(abs(offset.x), 4 * 0.25 + 1e-9)
            XCTAssertLessThanOrEqual(abs(offset.y), 4 * 0.25 + 1e-9)
        }
    }

    func testHealthLagFollowsDownSlowlyAndJumpsUp() {
        var shown = 1.0
        shown = FxMath.lag(shown, towards: 0.4, dt: 1.0 / 60, rate: FxStyle.healthLagRate)
        XCTAssertGreaterThan(shown, 0.4, "läuft nach")
        XCTAssertLessThan(shown, 1)
        for _ in 0..<60 { shown = FxMath.lag(shown, towards: 0.4, dt: 1.0 / 60, rate: FxStyle.healthLagRate) }
        XCTAssertEqual(shown, 0.4, accuracy: 1e-9, "nach einer Sekunde angekommen")
        XCTAssertEqual(FxMath.lag(0.4, towards: 1, dt: 1.0 / 60, rate: FxStyle.healthLagRate), 1, "Neustart springt")
    }

    func testFrameStats() {
        var stats = FrameStats()
        for _ in 0..<59 { stats.add(1.0 / 60) }
        stats.add(0.05)
        stats.add(0)
        XCTAssertEqual(stats.frames, 60)
        XCTAssertEqual(stats.worstMS, 50, accuracy: 1e-9)
        XCTAssertEqual(stats.averageFPS, 60 / (59.0 / 60 + 0.05), accuracy: 1e-9)
    }

    /// L-1, D-300: Stocker über 25 ms, Ruckler über 50 ms, Perzentile nach Rang.
    func testFrameStatsCountsStuttersAndHitches() {
        var stats = FrameStats()
        for _ in 0..<96 { stats.add(1.0 / 60) }
        stats.add(0.030)
        stats.add(0.030)
        stats.add(0.060)
        stats.add(0.186)
        XCTAssertEqual(stats.frames, 100)
        XCTAssertEqual(stats.stutters, 4, "alles über 25 ms")
        XCTAssertEqual(stats.hitches, 2, "alles über 50 ms")
        XCTAssertEqual(stats.percentileMS(0.95), 1000.0 / 60, accuracy: 1e-9)
        XCTAssertEqual(stats.percentileMS(0.99), 60, accuracy: 1e-9)
        XCTAssertEqual(stats.percentileMS(1), 186, accuracy: 1e-9)
        XCTAssertEqual(FrameStats().percentileMS(0.99), 0)
        XCTAssertEqual(stats.hitchesPerMinute, 2 / stats.total * 60, accuracy: 1e-9)
    }

    // MARK: Bildfolgen (FX 02)

    func testWalkFrameFollowsDistanceAndLoopsAfterTwoSteps() {
        let stride = 0.25
        XCTAssertEqual(FxMath.walkFrame(distance: 0, phase: 0, stride: stride, frames: 8), 0)
        // Ein Bild je Achtel des Doppelschritts, aufsteigend.
        var last = -1
        for index in 0..<8 {
            let frame = FxMath.walkFrame(distance: (Double(index) + 0.5) * 2 * stride / 8, phase: 0, stride: stride, frames: 8)
            XCTAssertEqual(frame, index)
            XCTAssertGreaterThan(frame, last)
            last = frame
        }
        for distance in Swift.stride(from: 0.0, through: 3.0, by: 0.07) {
            XCTAssertEqual(FxMath.walkFrame(distance: distance, phase: 0.2, stride: stride, frames: 8),
                           FxMath.walkFrame(distance: distance + 2 * stride, phase: 0.2, stride: stride, frames: 8),
                           "Folge wiederholt sich nach zwei Schritten")
        }
    }

    /// Die Strecke bestimmt das Bild, nicht die Bildrate: Mit 30 und mit 120
    /// Bildern je Sekunde steht der Gegner an derselben Stelle im selben Bild.
    func testWalkFrameDoesNotDependOnFrameRate() {
        // 0,8 liegt mitten in Bild 5; auf einer Bildgrenze entschiede Rundung.
        let speed = 0.8
        for fps in [30.0, 60.0, 120.0] {
            var distance = 0.0
            for _ in 0..<Int(fps) { distance += speed / fps }
            XCTAssertEqual(FxMath.walkFrame(distance: distance, phase: 0, stride: 0.24, frames: 8),
                           FxMath.walkFrame(distance: speed, phase: 0, stride: 0.24, frames: 8), "\(fps) fps")
        }
    }

    func testWalkFramePhaseShiftsAndBadInputIsSafe() {
        XCTAssertEqual(FxMath.walkFrame(distance: 0, phase: 0.5, stride: 0.25, frames: 8), 4)
        XCTAssertEqual(FxMath.walkFrame(distance: 1, phase: 0, stride: 0, frames: 8), 0)
        XCTAssertEqual(FxMath.walkFrame(distance: 1, phase: 0, stride: 0.25, frames: 0), 0)
    }

    func testOnceFrameRunsThroughAndHoldsTheLast() {
        XCTAssertEqual(FxMath.onceFrame(0, frames: 6), 0)
        XCTAssertEqual(FxMath.onceFrame(0.5, frames: 6), 3)
        XCTAssertEqual(FxMath.onceFrame(1, frames: 6), 5)
        XCTAssertEqual(FxMath.onceFrame(7, frames: 6), 5)
        XCTAssertEqual(FxMath.onceFrame(-1, frames: 6), 0)
    }

    // MARK: Laufen (A-1)

    /// Ein Aufsetzen je Schritt, gleich ob in vielen kleinen Bildern oder einem
    /// großen Sprung; rückwärts (Neustart) und bei Stillstand keins.
    func testFootfallsCountEachStepOnce() {
        let stride = 0.24
        var small = 0, distance = 0.0
        while distance < 4.8 {
            small += FxMath.footfalls(from: distance, to: distance + 0.013, stride: stride, phase: 0.37)
            distance += 0.013
        }
        let big = FxMath.footfalls(from: 0, to: distance, stride: stride, phase: 0.37)
        XCTAssertEqual(small, big)
        XCTAssertEqual(big, 20, accuracy: 1)
        XCTAssertEqual(FxMath.footfalls(from: 2, to: 1, stride: stride, phase: 0), 0)
        XCTAssertEqual(FxMath.footfalls(from: 1, to: 1, stride: stride, phase: 0), 0)
        XCTAssertEqual(FxMath.footfalls(from: 0, to: 1, stride: 0, phase: 0), 0)
    }

    /// Der Schatten wird beim Aufsetzen breit, in der Luft nicht.
    func testContactPeaksWhenTheFootLands() {
        let gait = FxStyle.gait(.raider)
        let landing = FxMath.pose(distance: 0, phase: 0, gait: gait)
        let airborne = FxMath.pose(distance: gait.stride / 2, phase: 0, gait: gait)
        XCTAssertEqual(landing.contact, 1, accuracy: 1e-9)
        XCTAssertEqual(airborne.contact, 0, accuracy: 1e-9)
    }

    func testApproachNeverOvershoots() {
        XCTAssertEqual(FxMath.approach(0, towards: 1, dt: 1, rate: 12), 1)
        let half = FxMath.approach(0, towards: 1, dt: 1 / 24.0, rate: 12)
        XCTAssertEqual(half, 0.5, accuracy: 1e-9)
        XCTAssertEqual(FxMath.approach(0.3, towards: 1, dt: 0, rate: 12), 0.3)
    }
}
