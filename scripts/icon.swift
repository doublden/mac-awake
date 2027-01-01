import AppKit
import Foundation

let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
func render(_ size: Int, _ file: String) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    let affine = NSAffineTransform()
    affine.scale(by: CGFloat(size) / 1024)
    affine.concat()
    let plate = NSBezierPath(roundedRect: NSRect(x: 72, y: 72, width: 880, height: 880), xRadius: 208, yRadius: 208)
    NSGradient(starting: NSColor(srgbRed: 0.20, green: 0.23, blue: 0.33, alpha: 1),
        ending: NSColor(srgbRed: 0.065, green: 0.08, blue: 0.13, alpha: 1))!.draw(in: plate, angle: -90)
    let bolt = NSBezierPath()
    bolt.move(to: NSPoint(x: 555,y: 823))
    bolt.line(to: NSPoint(x: 292,y: 486))
    bolt.curve(to: NSPoint(x: 312,y: 452), controlPoint1: NSPoint(x: 277,y: 464), controlPoint2: NSPoint(x: 288,y: 452))
    bolt.line(to: NSPoint(x: 473,y: 452))
    bolt.line(to: NSPoint(x: 432,y: 240))
    bolt.curve(to: NSPoint(x: 468,y: 226), controlPoint1: NSPoint(x: 426,y: 221), controlPoint2: NSPoint(x: 450,y: 210))
    bolt.line(to: NSPoint(x: 730,y: 565))
    bolt.curve(to: NSPoint(x: 710,y: 600), controlPoint1: NSPoint(x: 747,y: 588), controlPoint2: NSPoint(x: 734,y: 600))
    bolt.line(to: NSPoint(x: 550,y: 600))
    bolt.line(to: NSPoint(x: 591,y: 809))
    bolt.curve(to: NSPoint(x: 555,y: 823), controlPoint1: NSPoint(x: 597,y: 828), controlPoint2: NSPoint(x: 572,y: 839))
    bolt.close()
    NSColor.white.setFill(); bolt.fill()
    NSColor(srgbRed: 0.25, green: 0.88, blue: 0.47, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 713,y: 202,width: 116,height: 116)).fill()
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(file))
}
for size in [16, 32, 128, 256, 512] {
    try render(size, "icon_\(size)x\(size).png")
    try render(size*2, "icon_\(size)x\(size)@2x.png")
}

// ICNS is a big-endian container of standard PNG icon representations.
let representations = [("icp4","16x16"),("icp5","32x32"),("icp6","32x32@2x"),
    ("ic07","128x128"),("ic08","256x256"),("ic09","512x512"),("ic10","512x512@2x"),
    ("ic11","16x16@2x"),("ic12","32x32@2x"),("ic13","128x128@2x"),("ic14","256x256@2x")]
func length(_ n: Int) -> Data { var b = UInt32(n).bigEndian; return withUnsafeBytes(of: &b) { Data($0) } }
var chunks = Data()
for (type, name) in representations {
    let png = try Data(contentsOf: folder.appendingPathComponent("icon_\(name).png"))
    chunks.append(Data(type.utf8)); chunks.append(length(png.count + 8)); chunks.append(png)
}
var icns = Data("icns".utf8); icns.append(length(chunks.count + 8)); icns.append(chunks)
try icns.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
