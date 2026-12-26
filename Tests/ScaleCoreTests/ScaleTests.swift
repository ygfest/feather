import Testing
import Foundation
@testable import ScaleCore

private struct Feed {
    var scale = Scale()
    var t = 0.0
    mutating func send(_ pressure: Double, count: Int = 24, contacts: Int = 1, session: UInt64 = 1) {
        for _ in 0..<count {
            scale.ingest(contacts: contacts, pressure: pressure, session: session, at: t)
            t += 1.0 / 30
        }
    }
}

@Test func tareAndLift() {
    var feed = Feed()
    feed.send(11)
    #expect(feed.scale.phase == .ready)
    feed.send(111, count: 5)
    #expect(feed.scale.phase == .settling && !feed.scale.canTare)
    feed.send(111)
    #expect(feed.scale.phase == .stable && feed.scale.grams == 100)
    feed.scale.tare()
    #expect(feed.scale.grams == 0 && feed.scale.reading == nil)
    feed.send(162)
    let id = feed.scale.reading?.id
    feed.send(0, contacts: 0)
    #expect(feed.scale.phase == .held && feed.scale.grams == 51)
    #expect(feed.scale.reading?.id == id)
    feed.send(6)
    feed.send(25)
    #expect(feed.scale.grams == 19)
}

@Test func wrongContactAndLiftBetweenPolls() {
    var feed = Feed()
    feed.send(12)
    feed.send(94, session: 3)
    #expect(feed.scale.phase == .lighter)
    feed.send(10, contacts: 2)
    #expect(feed.scale.phase == .multiple)
    feed.send(10)
    feed.send(11)
    #expect(feed.scale.phase == .ready && feed.scale.grams == 0)
    feed.send(280)
    #expect(feed.scale.phase == .overload && feed.scale.reading == nil)
}

@Test func freshEvidenceOnly() {
    var feed = Feed()
    feed.send(7)
    for i in 0..<40 { feed.send(i.isMultiple(of: 2) ? 66 : 83, count: 1) }
    #expect(feed.scale.phase == .settling && feed.scale.reading == nil)
    feed.send(57)
    #expect(feed.scale.reading?.grams == 50)
    feed.scale.expire(at: feed.t + 1)
    #expect(feed.scale.reading == nil && feed.scale.phase == .idle)
    feed.send(.nan)
    #expect(feed.scale.phase == .idle)
}

@Test func historyRoundTripAndUnits() throws {
    let readings = [Reading(grams: 28.349523125)]
    let stored = try JSONEncoder().encode(readings)
    #expect(try JSONDecoder().decode([Reading].self, from: stored) == readings)
    #expect(MassUnit.ounces.format(readings[0].grams) == "1.00")
    #expect(MassUnit.carats.format(1) == "5.0")
    #expect(MassUnit.grams.format(0) == "0.0")
}

@Test func tolerateIsolatedSpikeButRejectStaleHold() {
    var feed = Feed()
    feed.send(6)
    feed.send(34)
    let first = feed.scale.reading
    feed.send(90, count: 1)
    #expect(feed.scale.reading == nil)
    feed.send(34, count: 1)
    #expect(feed.scale.reading?.grams == 28 && feed.scale.reading == first)
    feed.send(62, count: 14)
    feed.send(0, contacts: 0)
    #expect(feed.scale.reading == nil && feed.scale.phase == .idle)
}

@Test func releaseAfterFingerPressureDrops() {
    var feed = Feed()
    feed.send(13)
    feed.send(63)
    feed.send(52, count: 3)
    feed.send(0, contacts: 0)
    #expect(feed.scale.phase == .held && feed.scale.reading?.grams == 50)
}
