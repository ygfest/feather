import Foundation

public enum MassUnit: String, CaseIterable, Sendable {
    case grams = "g", ounces = "oz", carats = "ct"

    public func format(_ grams: Double) -> String {
        switch self {
        case .grams: String(format: "%.1f", grams)
        case .ounces: String(format: "%.2f", grams / 28.349523125)
        case .carats: String(format: "%.1f", grams * 5)
        }
    }
}

public struct Reading: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let grams: Double
    public let date: Date

    public init(grams: Double, date: Date = .now) {
        id = UUID()
        self.grams = grams
        self.date = date
    }
}

public struct Scale: Sendable {
    public enum Phase: Sendable {
        case idle, multiple, zeroing, lighter, ready, settling, stable, held, overload
    }
    public static let limit = 250.0
    public private(set) var phase = Phase.idle
    public private(set) var grams = 0.0
    public private(set) var reading: Reading?
    public var canTare: Bool { phase == .stable || phase == .ready }

    private var samples: [(time: Double, pressure: Double)] = []
    private var session: UInt64?
    private var offset: Double?
    private var lastStable: Reading?
    private var lastTime: Double?
    private var stableTime: Double?

    public init() {}

    public mutating func tare() {
        guard canTare, !samples.isEmpty else { return }
        offset = median
        grams = 0
        phase = .ready
        reading = nil
        lastStable = nil
    }

    private var median: Double {
        samples.map(\.pressure).sorted()[samples.count / 2]
    }

    public mutating func expire(at time: Double) {
        if let lastTime, time - lastTime > 0.35 {
            // Loss of the stream isn't evidence of a deliberate lift.
            self = Scale()
        }
    }

    public mutating func ingest(contacts: Int, pressure: Double, session id: UInt64, at time: Double) {
        expire(at: time)
        // Allow the brief pressure change as the fingertip leaves the glass,
        // but don't hold a stale result after the load has been moving.
        if let stableTime, time - stableTime > 0.4 { lastStable = nil }
        if contacts == 0 {
            let held = lastStable
            self = Scale()
            if let held {
                phase = .held
                reading = held
                lastStable = held
                grams = held.grams
            }
            return
        }
        guard contacts == 1 else {
            self = Scale()
            phase = .multiple
            lastTime = time
            return
        }
        guard pressure.isFinite, pressure >= 0 else { self = Scale(); return }
        if session != id { self = Scale(); session = id }
        if let lastTime, time <= lastTime { return }
        lastTime = time

        samples.append((time, pressure))
        samples.removeAll { time - $0.time > 0.65 }
        let center = median
        let recent = samples.suffix(5).map(\.pressure).sorted()
        let live = recent[recent.count / 2]
        let settled = samples.count >= 10 && time - samples[0].time >= 0.5
            && abs(pressure - center) <= 2.5
            && samples.count(where: { abs($0.pressure - center) > 2.5 }) <= 1

        guard let offset else {
            if live > 40 {
                phase = .lighter
            } else if settled && center <= 40 {
                self.offset = center
                phase = .ready
            } else {
                phase = .zeroing
            }
            return
        }

        grams = max(0, (settled ? center : live) - offset)
        reading = nil
        if grams > Self.limit {
            phase = .overload
            lastStable = nil
        } else if !settled {
            phase = .settling
        } else if grams < 2 {
            phase = .ready
            grams = 0
            lastStable = nil
        } else {
            phase = .stable
            stableTime = time
            // A small wobble shouldn't create duplicate saved readings.
            if let previous = lastStable, abs(previous.grams - grams) <= 1 {
                grams = previous.grams
            } else {
                lastStable = Reading(grams: grams)
            }
            reading = lastStable
        }
    }
}
