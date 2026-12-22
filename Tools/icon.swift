import AppKit
// Zeichnet das App-Symbol: untergehende Sonne über dem Horizont.
let out = CommandLine.arguments[1]
func png(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    ctx.cgContext.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    func c(_ r: Double, _ g: Double, _ b: Double) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    NSBezierPath(roundedRect: body, xRadius: 186, yRadius: 186).addClip()
    NSGradient(colors: [c(0.98, 0.42, 0.16), c(0.72, 0.09, 0.12), c(0.20, 0.02, 0.07)])!.draw(in: body, angle: 90)
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(rect: NSRect(x: 100, y: 420, width: 824, height: 504)).addClip()
    NSGradient(colors: [c(1, 0.86, 0.55), c(1, 0.45, 0.2)])!
        .draw(in: NSBezierPath(ovalIn: NSRect(x: 292, y: 200, width: 440, height: 440)), angle: -90)
    NSGraphicsContext.restoreGraphicsState()
    c(0.16, 0.01, 0.05).setFill()
    NSRect(x: 100, y: 100, width: 824, height: 320).fill()
    for (i, w) in [380.0, 250, 120].enumerated() {
        NSColor(srgbRed: 1, green: 0.42, blue: 0.2, alpha: 0.9 - Double(i) * 0.25).setFill()
        NSBezierPath(roundedRect: NSRect(x: 512 - w / 2, y: 342 - Double(i) * 70, width: w, height: 26), xRadius: 13, yRadius: 13).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}
for s in [16, 32, 128, 256, 512] {
    try! png(s).write(to: URL(fileURLWithPath: "\(out)/icon_\(s)x\(s).png"))
    try! png(s * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(s)x\(s)@2x.png"))
}
