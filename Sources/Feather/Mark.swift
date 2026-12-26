import SwiftUI

struct FeatherMark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: .init(x: 6, y: 92))
        p.addLine(to: .init(x: 19, y: 68))
        p.addCurve(to: .init(x: 92, y: 5), control1: .init(x: 17, y: 22),
                   control2: .init(x: 61, y: 4))
        p.addQuadCurve(to: .init(x: 83, y: 39), control: .init(x: 92, y: 26))
        p.addLine(to: .init(x: 59, y: 49))
        p.addLine(to: .init(x: 78, y: 47))
        p.addQuadCurve(to: .init(x: 61, y: 66), control: .init(x: 72, y: 58))
        p.addLine(to: .init(x: 43, y: 69))
        p.addLine(to: .init(x: 54, y: 72))
        p.addQuadCurve(to: .init(x: 27, y: 77), control: .init(x: 42, y: 78))
        p.addQuadCurve(to: .init(x: 70, y: 21), control: .init(x: 42, y: 47))
        p.addQuadCurve(to: .init(x: 12, y: 96), control: .init(x: 32, y: 49))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: rect.width / 100, y: rect.height / 100))
    }
}
