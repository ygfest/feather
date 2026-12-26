import ScaleCore
import SwiftUI

extension Color {
    static let paper = Color(red: 0.965, green: 0.957, blue: 0.937)
    static let ink = Color(red: 0.12, green: 0.13, blue: 0.14)
    static let mutedInk = Color(red: 0.37, green: 0.37, blue: 0.36)
    static let ember = Color(red: 0.95, green: 0.305, blue: 0.105)
    static let pine = Color(red: 0.03, green: 0.42, blue: 0.30)
}

struct Dial: View {
    let grams: Double
    let unit: MassUnit
    let overloaded: Bool

    var body: some View {
        ZStack(alignment: .bottom) {
            Graduations(progress: min(1, grams / Scale.limit))
                .animation(.easeOut(duration: 0.14), value: grams)
            VStack(spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(overloaded ? "—" : unit.format(grams))
                        .font(.system(size: 86, weight: .medium, design: .rounded))
                        .monospacedDigit().tracking(-1)
                    Text(unit.rawValue)
                        .font(.system(size: 25, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.mutedInk)
                }
                .lineLimit(1).minimumScaleFactor(0.62)
                .frame(width: 292, height: 96)
                Text("RANGE 0–250 G").tracking(1.6)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.mutedInk)
            }
            .padding(.bottom, 5)
        }
        .frame(width: 456, height: 240)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(overloaded ? "Over range" : "\(unit.format(grams)) \(unit.rawValue)")
    }
}

private struct Graduations: View, Animatable {
    nonisolated var progress: Double
    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let radius = size.width / 2 - 14
            func point(_ fraction: Double, _ r: CGFloat) -> CGPoint {
                CGPoint(x: size.width / 2 - cos(.pi * fraction) * r,
                        y: size.height - 12 - sin(.pi * fraction) * r)
            }
            for i in 0...100 {
                let f = Double(i) / 100
                let major = i.isMultiple(of: 20)
                let medium = i.isMultiple(of: 4)
                let length: CGFloat = major ? 25 : medium ? 16 : 8
                var tick = Path()
                tick.move(to: point(f, radius))
                tick.addLine(to: point(f, radius - length))
                let ink: Color = major ? .ink : .ink.opacity(medium ? 0.56 : 0.32)
                context.stroke(tick, with: .color(f < progress ? .ember : ink),
                               lineWidth: major ? 2.5 : 1.25)
                if major {
                    let label = Text("\(i * 5 / 2)").font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(.mutedInk)
                    context.draw(label, at: point(f, radius - 44))
                }
            }
            var needle = Path()
            needle.move(to: point(progress, radius - 31))
            needle.addLine(to: point(progress, radius + 5))
            context.stroke(needle, with: .color(.ember), style: .init(lineWidth: 5, lineCap: .round))
        }
    }
}
