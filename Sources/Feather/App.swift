import SwiftUI
import ScaleCore
import Trackpad

@main
struct FeatherApp: App {
    var body: some Scene {
        Window("Feather", id: "scale") {
            ScaleWindow()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

@MainActor @Observable
final class Instrument {
    private(set) var scale = Scale()
    private(set) var errorMessage: String?
    private(set) var history: [Reading]
    private var lastFrame: UInt64 = 0
    private var listening = false
    private let historyKey = "savedMasses"

    init() {
        let data = UserDefaults.standard.data(forKey: historyKey) ?? Data()
        history = (try? JSONDecoder().decode([Reading].self, from: data)) ?? []
    }

    var saved: Bool {
        guard let reading = scale.reading else { return false }
        return history.contains { $0.id == reading.id }
    }

    func save() {
        guard let reading = scale.reading, !saved else { return }
        history = [reading] + history.prefix(99)
        persist()
    }

    func delete(_ entry: Reading) {
        history.removeAll { $0.id == entry.id }
        persist()
    }

    private func persist() {
        UserDefaults.standard.set(try? JSONEncoder().encode(history), forKey: historyKey)
    }

    func resume() {
        guard !listening, scale.phase != .held else { return }
        lastFrame = 0
        errorMessage = nil
        switch pad_start() {
        case PadReady: listening = true
        case PadMissingAPI: errorMessage = "The trackpad API is unavailable on this macOS version."
        case PadNoDevice: errorMessage = "Connect using a MacBook with a built-in Force Touch trackpad."
        default: errorMessage = "The trackpad could not start. Try reconnecting."
        }
    }

    func pause() {
        if listening { pad_stop() }
        listening = false
        if scale.phase != .held { scale = Scale() }
    }

    func zeroOrRestart() {
        if scale.phase == .held || errorMessage != nil {
            scale = Scale()
            resume()
        } else {
            scale.tare()
        }
    }

    func poll() {
        guard listening else { return }
        let frame = pad_read()
        let now = Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1e9
        if frame.timeNS != lastFrame {
            lastFrame = frame.timeNS
            let time = Double(frame.timeNS) / 1e9
            if now - time < 0.35 {
                scale.ingest(contacts: Int(frame.contacts), pressure: Double(frame.pressure),
                             session: frame.session, at: time)
                if scale.phase == .held { pause() }
                return
            }
        }
        if scale.phase != .idle { scale.expire(at: now) }
    }
}

enum Panel: String, Identifiable {
    case history, help
    var id: String { rawValue }
}

struct ScaleWindow: View {
    @Environment(\.scenePhase) private var activity
    @AppStorage("unit") private var unit = MassUnit.grams
    @State private var meter = Instrument()
    @State private var panel: Panel?
    @State private var minimized = false
    private var active: Bool { activity == .active && !minimized && panel == nil }

    var body: some View {
        Dashboard(scale: meter.scale, unit: $unit, saved: meter.saved, error: meter.errorMessage,
                  show: { panel = $0 }, zero: meter.zeroOrRestart, save: meter.save)
            .sheet(item: $panel) { item in
                DetailPanel(item: item, history: meter.history, unit: unit, delete: meter.delete)
            }
            .onChange(of: active, initial: true) { _, enabled in
                if enabled { meter.resume() } else { meter.pause() }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didMiniaturizeNotification)) { _ in
                minimized = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didDeminiaturizeNotification)) { _ in
                minimized = false
            }
            .onReceive(Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()) { _ in
                meter.poll()
            }
            .onDisappear { meter.pause() }
    }
}
