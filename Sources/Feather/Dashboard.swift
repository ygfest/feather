import SwiftUI
import ScaleCore

struct Dashboard: View {
    let scale: Scale
    @Binding var unit: MassUnit
    let saved: Bool
    let error: String?
    let show: (Panel) -> Void
    let zero: () -> Void
    let save: () -> Void

    private var status: (String, String, String) {
        if let error { return ("exclamationmark.triangle", "Trackpad unavailable", error) }
        switch scale.phase {
        case .idle: return ("touchid", "Rest one finger on the trackpad", "Keep the pad empty while Feather sets zero.")
        case .multiple: return ("hand.raised", "Use just one finger", "Lift everything, then start again with one fingertip.")
        case .lighter: return ("arrow.up", "Lighten your touch", "Remove the object and rest your finger gently.")
        case .zeroing: return ("scope", "Setting zero…", "Hold your finger still. Leave the pad empty.")
        case .ready: return ("plus.circle", "Place a small object", "Keep your fingertip in place with the same pressure.")
        case .settling: return ("waveform.path", "Measuring…", "Hold still until the reading settles.")
        case .stable: return ("checkmark.circle", "Stable reading", "Lift your finger to hold this reading or press Space to tare.")
        case .held: return ("pause.circle", "Reading held", "Clear the trackpad before weighing again.")
        case .overload: return ("exclamationmark.triangle", "Over 250 g", "Remove the object and lift your finger.")
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                FeatherMark().frame(width: 28, height: 28).foregroundStyle(Color.ember)
                Text("Feather").font(.system(size: 23, weight: .bold, design: .rounded))
                Spacer()
                tool("clock.arrow.circlepath", "Saved readings", .history)
                tool("questionmark", "How to weigh", .help)
            }
            .padding(.horizontal, 32)
            Dial(grams: scale.grams, unit: unit, overloaded: scale.phase == .overload)
                .padding(.top, 24)
            HStack(spacing: 3) {
                ForEach(MassUnit.allCases, id: \.self) { choice in
                    Button { unit = choice } label: {
                        Text(choice.rawValue)
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 57, height: 29)
                            .background(unit == choice ? Color.ink : .clear, in: Capsule())
                            .foregroundStyle(unit == choice ? .white : Color.mutedInk)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(unit == choice ? .isSelected : [])
                }
            }
            .padding(4)
            .background(Color.ink.opacity(0.06), in: Capsule())
            .padding(.vertical, 24)

            Rectangle().fill(Color.ink.opacity(0.12)).frame(height: 1).padding(.horizontal, 32)
            VStack(spacing: 7) {
                HStack(spacing: 7) {
                    Image(systemName: status.0)
                        .foregroundStyle(scale.reading != nil || scale.phase == .ready ? Color.pine : Color.ember)
                    Text(status.1)
                }
                .font(.system(size: 17, weight: .semibold))
                Text(status.2).foregroundStyle(Color.mutedInk)
                    .font(.system(size: 14)).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 18).frame(height: 101)

            HStack(spacing: 12) {
                let restart = scale.phase == .held || error != nil
                Button(action: zero) {
                    Label(error != nil ? "Retry" : restart ? "Weigh again" : "Tare",
                          systemImage: restart ? "arrow.clockwise" : "scope")
                }
                .keyboardShortcut(.space, modifiers: [])
                .buttonStyle(ActionStyle(primary: false))
                .disabled(!restart && !scale.canTare)
                .help("Space")
                Button(action: save) {
                    Label(saved ? "Saved" : "Save reading", systemImage: saved ? "checkmark" : "bookmark")
                }
                .keyboardShortcut(.return, modifiers: [])
                .buttonStyle(ActionStyle(primary: true))
                .disabled(scale.reading == nil || saved)
                .help("Return")
            }
            .padding(.horizontal, 32)
        }
        .frame(width: 520)
        .padding(.top, 16).padding(.bottom, 30)
        .foregroundStyle(Color.ink)
        .background(Color.paper.ignoresSafeArea())
        .preferredColorScheme(.light)
    }

    private func tool(_ symbol: String, _ hint: String, _ destination: Panel) -> some View {
        Button { show(destination) } label: {
            Image(systemName: symbol).font(.system(size: 15, weight: .medium))
                .frame(width: 34, height: 34)
                .background(Color.ink.opacity(0.06), in: Circle())
        }
        .buttonStyle(.plain).help(hint).accessibilityLabel(hint)
    }
}

private struct ActionStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    let primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 47)
            .foregroundStyle(primary && enabled ? Color.white : Color.ink.opacity(enabled ? 1 : 0.5))
            .background(primary && enabled ? Color.ink : Color.ink.opacity(primary ? 0.09 : 0.03),
                        in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.ink.opacity(0.11)))
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

struct DetailPanel: View {
    @Environment(\.dismiss) private var dismiss
    let item: Panel
    let history: [Reading]
    let unit: MassUnit
    let delete: (Reading) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                Text(item == .history ? "Saved readings" : "How to weigh")
                    .font(.title2.bold())
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if item == .help {
                instruction("1", "Start empty", "Rest one finger lightly on the trackpad. Wait for zero.")
                instruction("2", "Add a small, dry object", "Keep your finger steady. For metal, lay down paper first and press Space to tare once stable.")
                instruction("3", "Hold and save", "When stable, lift your finger to hold. Return saves the reading. Space starts again.")
                Divider()
                Text("Estimates only. Finger pressure affects the result. Avoid heavy or sharp objects. The 250 g display range is a software choice, not a hardware rating.")
                    .foregroundStyle(.secondary)
            } else if history.isEmpty {
                ContentUnavailableView("No readings yet", systemImage: "bookmark",
                    description: Text("Press Return when a measurement is stable to save it here."))
                    .frame(height: 210)
            } else {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(history) { entry in
                            HStack {
                                Text("\(unit.format(entry.grams)) \(unit.rawValue)")
                                    .font(.headline.monospacedDigit())
                                Spacer()
                                Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                    .foregroundStyle(.secondary)
                                Button(role: .destructive) { delete(entry) } label: {
                                    Image(systemName: "trash")
                                }.buttonStyle(.borderless).help("Delete reading")
                            }
                            Divider()
                        }
                    }.padding(.trailing, 10)
                }.frame(height: 260)
                Text("The 100 most recent saves stay on this Mac.").foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 356).padding(26)
    }

    private func instruction(_ number: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 13) {
            Text(number).bold().frame(width: 26, height: 26)
                .background(Color.ember.opacity(0.13), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(title).bold()
                Text(body).foregroundStyle(.secondary)
            }
        }
    }
}
