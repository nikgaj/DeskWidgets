// Draws the app icon. Usage: swift Scripts/make-icon.swift App/Assets.xcassets/AppIcon.appiconset
import AppKit
import SwiftUI

struct Icon: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 185, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.13, green: 0.20, blue: 0.36), Color(red: 0.05, green: 0.08, blue: 0.17)], startPoint: .top, endPoint: .bottom))
            Grid(horizontalSpacing: 44, verticalSpacing: 44) {
                GridRow {
                    tile(Color(red: 0.97, green: 0.94, blue: 0.87)) {
                        ZStack {
                            ForEach(0..<12, id: \.self) { i in
                                Capsule().fill(.black.opacity(0.75)).frame(width: 9, height: 26).offset(y: -104).rotationEffect(.degrees(Double(i) * 30))
                            }
                            Capsule().fill(.black.opacity(0.85)).frame(width: 20, height: 74).offset(y: -30).rotationEffect(.degrees(-55))
                            Capsule().fill(Color(red: 0.78, green: 0.2, blue: 0.12)).frame(width: 14, height: 104).offset(y: -44).rotationEffect(.degrees(60))
                            Circle().fill(Color(red: 0.78, green: 0.2, blue: 0.12)).frame(width: 30)
                        }
                    }
                    tile(Color(red: 0.35, green: 0.68, blue: 0.98)) {
                        Image(systemName: "cloud.sun.fill").symbolRenderingMode(.palette).foregroundStyle(.white, Color(red: 1, green: 0.85, blue: 0.4)).font(.system(size: 150))
                    }
                }
                GridRow {
                    tile(Color(red: 0.43, green: 0.88, blue: 0.71)) {
                        Circle().trim(from: 0, to: 0.7).stroke(Color(red: 0.03, green: 0.2, blue: 0.2), style: .init(lineWidth: 34, lineCap: .round)).rotationEffect(.degrees(-90)).padding(66)
                    }
                    tile(Color(red: 0.93, green: 0.42, blue: 0.36)) {
                        Text("26").font(.system(size: 170, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    }
                }
            }
        }
        .frame(width: 824, height: 824).padding(100)
    }
    func tile<V: View>(_ c: Color, @ViewBuilder _ v: () -> V) -> some View {
        RoundedRectangle(cornerRadius: 74, style: .continuous).fill(c).overlay(v()).frame(width: 300, height: 300)
    }
}

@MainActor func run() throws {
    let out = URL(filePath: CommandLine.arguments[1])
    var images: [[String: String]] = []
    for (pt, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
        let r = ImageRenderer(content: Icon())
        r.scale = CGFloat(pt * scale) / 1024
        let name = "icon_\(pt)@\(scale)x.png"
        try NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: out.appending(path: name))
        images.append(["idiom": "mac", "size": "\(pt)x\(pt)", "scale": "\(scale)x", "filename": name])
    }
    try JSONSerialization.data(withJSONObject: ["images": images, "info": ["author": "xcode", "version": 1]], options: [.prettyPrinted, .sortedKeys])
        .write(to: out.appending(path: "Contents.json"))
}
try MainActor.assumeIsolated { try run() }
