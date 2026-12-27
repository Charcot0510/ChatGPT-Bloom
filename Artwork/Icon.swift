import Cocoa

var payload = Data()
func chunk(_ tag: String, _ data: Data) -> Data {
  var length = UInt32(data.count + 8).bigEndian
  return Data(tag.utf8) + withUnsafeBytes(of: &length) { Data($0) } + data
}
let tags = [
  16: ["icp4", "ic11"], 32: ["icp5", "ic12"], 128: ["ic07", "ic13"], 256: ["ic08", "ic14"],
  512: ["ic09", "ic10"],
]
for n in [16, 32, 128, 256, 512] {
  for k in 1...2 {
    let size = n * k
    let img = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: img)
    let c = NSGraphicsContext.current!.cgContext
    let s = Double(size) / 1024
    c.scaleBy(x: s, y: s)
    let outline = NSBezierPath(
      roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 194, yRadius: 194)
    outline.addClip()
    NSGradient(
      starting: NSColor(srgbRed: 0.015, green: 0.03, blue: 0.11, alpha: 1),
      ending: NSColor(srgbRed: 0.12, green: 0.25, blue: 0.39, alpha: 1))!.draw(
        in: outline, angle: 65)
    c.translateBy(x: 512, y: 512)
    for _ in 0..<6 {
      for i in 0...13 {
        let t = Double(i) / 13
        let a = 1.5 * t
        let r = 335 - 235 * t
        let rad = 8 + 24 * t * t
        c.setFillColor(
          red: 0.45 + 0.55 * t, green: 0.85 + 0.15 * t, blue: 1, alpha: 0.55 + t * 0.45)
        c.fillEllipse(
          in: CGRect(x: cos(a) * r - rad, y: sin(a) * r - rad, width: rad * 2, height: rad * 2))
      }
      c.rotate(by: .pi / 3)
    }
    NSGraphicsContext.current = nil
    payload += chunk(tags[n]![k - 1], img.representation(using: .png, properties: [:])!)
  }
}
try chunk("icns", payload).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
