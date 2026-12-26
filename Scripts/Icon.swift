import SwiftUI

@main
struct Icon {
    @MainActor static func main() throws {
        _ = NSApplication.shared
        let directory = URL(fileURLWithPath: CommandLine.arguments[1])
        let shape = RoundedRectangle(cornerRadius: 188, style: .continuous)
        let tile = ZStack {
            shape.fill(LinearGradient(colors: [Color(white: 0.25), Color(white: 0.09)],
                                      startPoint: .top, endPoint: .bottom))
                .overlay(shape.stroke(.white.opacity(0.2), lineWidth: 4))
                .frame(width: 830, height: 830)
                .shadow(color: .black.opacity(0.25), radius: 22, y: 14)
            FeatherMark()
                .fill(LinearGradient(colors: [.orange, Color(red: 1, green: 0.26, blue: 0.08)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 594, height: 594)
        }.frame(width: 1024, height: 1024)
        for size in [16, 32, 128, 256, 512] {
            for multiple in [1, 2] {
                let renderer = ImageRenderer(content: tile)
                renderer.scale = CGFloat(size * multiple) / 1024
                guard let image = renderer.cgImage,
                      let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                else { throw CocoaError(.fileWriteUnknown) }
                let suffix = multiple == 1 ? "" : "@2x"
                try data.write(to: directory.appendingPathComponent("icon_\(size)x\(size)\(suffix).png"))
            }
        }
    }
}
