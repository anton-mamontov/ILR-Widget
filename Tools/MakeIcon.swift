import AppKit
import SwiftUI

struct AppIcon: View {
    private let columns = 7
    private let rows = 5
    private let filled = 12

    var body: some View {
        ZStack {
            Palette.background
                .clipShape(RoundedRectangle(cornerRadius: 185, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 185, style: .continuous)
                        .strokeBorder(.white.opacity(0.08), lineWidth: 4)
                }
                .frame(width: 824, height: 824)
                .shadow(color: .black.opacity(0.35), radius: 24, y: 12)

            VStack(spacing: 46) {
                Text("ILR")
                    .font(.system(size: 210, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.glow)
                grid
            }
            .offset(y: 10)
        }
        .frame(width: 1024, height: 1024)
    }

    private var grid: some View {
        VStack(spacing: 18) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 18) {
                    ForEach(0..<columns, id: \.self) { column in
                        square(index: row * columns + column)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func square(index: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        if index < filled {
            shape.fill(Palette.glow(at: Double(index) / Double(filled - 1)))
                .frame(width: 62, height: 62)
        } else if index == filled {
            shape.fill(.white)
                .frame(width: 62, height: 62)
                .shadow(color: .white.opacity(0.9), radius: 18)
        } else {
            shape.fill(.white.opacity(0.14))
                .frame(width: 62, height: 62)
        }
    }
}

extension Palette {
    static func glow(at fraction: Double) -> Color {
        let from = fraction < 0.5 ? gold : peach
        let to = fraction < 0.5 ? peach : rose
        let mix = fraction < 0.5 ? fraction * 2 : (fraction - 0.5) * 2
        let a = NSColor(from).usingColorSpace(.sRGB)!
        let b = NSColor(to).usingColorSpace(.sRGB)!
        return Color(
            red: a.redComponent + (b.redComponent - a.redComponent) * mix,
            green: a.greenComponent + (b.greenComponent - a.greenComponent) * mix,
            blue: a.blueComponent + (b.blueComponent - a.blueComponent) * mix
        )
    }
}

@MainActor
func writePNG(size: Int, to url: URL) throws {
    let renderer = ImageRenderer(content: AppIcon())
    renderer.scale = CGFloat(size) / 1024
    guard let image = renderer.cgImage else { throw CocoaError(.fileWriteUnknown) }
    let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    try data.write(to: url)
}

@main
struct MakeIcon {
    @MainActor
    static func main() throws {
        let appIconSet = URL(fileURLWithPath: CommandLine.arguments[1])
        try FileManager.default.createDirectory(at: appIconSet, withIntermediateDirectories: true)
        for points in [16, 32, 128, 256, 512] {
            try writePNG(size: points, to: appIconSet.appendingPathComponent("icon_\(points)x\(points).png"))
            try writePNG(size: points * 2, to: appIconSet.appendingPathComponent("icon_\(points)x\(points)@2x.png"))
        }
    }
}
