import Cocoa
import ImageIO

let target =
  [
    URL(fileURLWithPath: "/Applications/ChatGPT.app"),
    FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      "Applications/ChatGPT.app"),
  ].first { FileManager.default.fileExists(atPath: $0.path) }
  ?? URL(fileURLWithPath: "/Applications/ChatGPT.app")
let duration = 11.5
let playbackRate = 1.2
let frameCount = Int(ceil(duration * 20 / playbackRate))
func smooth(_ x: Double) -> Double {
  let a = min(1, max(0, x))
  return a * a * (3 - 2 * a)
}
var seed: UInt64 = 3241
func randomUnit() -> Double {
  seed = seed &* 6_364_136_223_846_793_005 &+ 1
  return Double(seed >> 32) / 4_294_967_296
}
struct Star {
  let x = randomUnit() - 0.5, y = randomUnit() - 0.5, z = randomUnit(), phase = randomUnit() * 6.28
}
let stars = (0..<1250).map { _ in Star() }

// Centerlines sampled from the installed 512 px icon, in top-left coordinates.
let sin60 = sqrt(3.0) / 2
let arcX = -46.5 + 80 * sin60 + 36.5
let arcY = -123 + 73 * sin60
// Stop at the outer intersection with the next petal's rotated circle.
let endAngle = atan2(arcY, arcX) + Double.pi / 6 + asin(hypot(arcX, arcY) / 146)
let length = 163 + 46.5 / sqrt(3.0) + 73 * (endAngle + 2 * Double.pi / 3)
func petal(_ j: Int, _ distance: Double) -> CGPoint {
  // Follow each petal from the outer arc to the central hexagon.
  let d = length - distance

  var x = -46.5
  var y = 46.5 / sqrt(3.0) - d
  let corner = 83 + 46.5 / sqrt(3.0)
  if d > corner {
    x += (d - corner) * sin60
    y = -83 - (d - corner) * 0.5
  }
  if d > corner + 80 {
    let a = -2 * Double.pi / 3 + (d - corner - 80) / 73
    x = arcX + 73 * cos(a)
    y = arcY + 73 * sin(a)
  }
  let a = Double(j) * Double.pi / 3
  return CGPoint(x: x * cos(a) - y * sin(a), y: -x * sin(a) - y * cos(a))
}
class Bloom: NSView {
  var t = 0.0
  override func draw(_ rect: NSRect) {
    let c = NSGraphicsContext.current!.cgContext
    c.saveGState()
    defer { c.restoreGState() }
    let w = bounds.width
    let h = bounds.height
    let s = min(w, h) / 900
    if window != nil {
      c.clear(bounds)
    } else {
      c.setFillColor(red: 0.18, green: 0.22, blue: 0.32, alpha: 1)
      c.fill(bounds)
    }
    c.setFillColor(gray: 0, alpha: smooth(t / 0.95))
    c.fill(bounds)
    c.translateBy(x: w / 2, y: h / 2)
    func glow(_ r: Double, _ strength: Double, _ white: Double) {
      if strength <= 0 || r < 1 { return }
      let colors = [
        NSColor(srgbRed: 1, green: 1, blue: 1, alpha: strength).cgColor,
        NSColor(
          srgbRed: 0.42 + 0.58 * white, green: 0.67 + 0.33 * white, blue: 1, alpha: strength * 0.68
        ).cgColor,
        NSColor(srgbRed: 0.13, green: 0.33, blue: 0.92, alpha: 0).cgColor,
      ]
      let g = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
        locations: [0, 0.34, 1])!
      c.drawRadialGradient(
        g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: r, options: [])
    }
    let rise = smooth((t - 0.65) / 1.05)
    let burst = smooth((t - 9.75) / 1.04)
    glow(h * 0.72, rise * 0.025, 0.75)
    for a in stars.prefix(1000) {
      let x = w * a.x
      let y = h * a.y
      let brightness = pow(a.z, 3)
      let b =
        smooth((t - 0.53 - a.z * 0.95) / 0.55)
        * (0.49 + 0.39 * brightness + 0.10 * sin(a.phase + t * (1.1 + 2 * a.z)))
      let r = max(0.39, s * (0.39 + 0.81 * brightness))
      let tint = sin(a.phase)
      c.setFillColor(red: 0.94 + 0.06 * tint, green: 0.95, blue: 0.93 - 0.07 * tint, alpha: b)
      c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }
    let lock = smooth((t - 7.98) / 1.24)
    let scale = s * (1 + burst * 0.65)
    c.scaleBy(x: scale, y: scale)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    let u = max(0, min(1, (t - 4.55) / 2.56))
    let origins: [CGPoint] = [
      .init(x: -0.41, y: -0.19), .init(x: -0.29, y: 0.38), .init(x: 0.08, y: 0.31),
      .init(x: 0.43, y: 0.21), .init(x: 0.26, y: -0.39), .init(x: -0.09, y: -0.34),
    ]
    let path = CGMutablePath()
    for j in 0..<6 {
      let origin = origins[(j + 3) % 6]
      let source = CGPoint(x: origin.x * w / s, y: origin.y * h / s)
      let bend = [0.19, -0.23, 0.31, 0.16, -0.25, 0.17][j]
      func flight(_ from: CGPoint, _ to: CGPoint, _ phase: Double, _ curve: Double) -> CGPoint {
        let k = smooth(phase)
        let wave = 4 * k * (1 - k) * curve
        let dx = to.x - from.x
        let dy = to.y - from.y
        return CGPoint(x: from.x + dx * k - dy * wave, y: from.y + dy * k + dx * wave)
      }
      func inbound(_ time: Double) -> CGPoint {
        flight(source, petal(j, 0), (time - 1.15) / 3.0, bend)
      }
      let progress = smooth(u)
      let head = t < 4.15 ? inbound(t) : petal(j, length * progress)
      let count = 30
      let step = length / Double(count)
      var sparkle = 0.0
      for m in 0..<count {
        let a = stars[1000 + j * count + m]
        let f = (Double(m) + 0.5) / Double(count)
        let target = length * f
        let p: CGPoint
        var r = 1.59 + 0.56 * a.z + 0.1 * sin(4 * t + a.phase)
        var intensity = 1 - lock
        if t < 4.15 {
          // Attract one nearby point at a time. Each follows the moving
          // leader for a short distance, then catches up and disappears.
          let startTime = 1.09 + 2.06 * f + 0.045 * a.x + 0.05 * sin(Double(j))
          let age = t - startTime
          let absorb = smooth((age - 0.75) / 0.16)
          sparkle += exp(-pow((age - 0.82) / 0.055, 2))
          if absorb >= 1 { continue }
          let anchor = inbound(startTime + 0.12)
          let destination = petal(j, 0)
          let heading = atan2(destination.y - source.y, destination.x - source.x)
          let side = (m + j) % 2 == 0 ? 1.0 : -1.0
          let angle = heading + side * (1.42 + 1.4 * a.y)
          let radius = 56 + 76 * a.z
          let limitX: Double = Double(w) / (2.0 * Double(s)) - 6.0
          let x: Double = max(-limitX, min(limitX, Double(anchor.x) + radius * cos(angle)))
          let limitY: Double = Double(h) / (2.0 * Double(s)) - 6.0
          let y: Double = max(-limitY, min(limitY, Double(anchor.y) + radius * sin(angle)))
          let start = CGPoint(x: x, y: y)
          let pull = smooth(age / 0.43)
          let lag = 0.39 * (1 - smooth((age - 0.43) / 0.46))
          p = flight(start, inbound(t - lag), age / 0.43, side * 0.14)
          r = (0.95 + 0.54 * a.z + 0.65 * pull + 0.45 * sin(pull * Double.pi)) * (1 - 0.65 * absorb)
          intensity =
            smooth((t - 0.48 - a.z * 0.35) / 0.48) * (0.64 + 0.36 * smooth(age / 0.12))
            * (1 - absorb)
        } else {
          // Release only after the leader passes each location on the petal.
          let passed = length * progress - target
          if passed <= 0 { continue }
          let settle = smooth(passed / 15)
          p = petal(j, target + passed * (1 - settle))
          intensity *= settle
        }
        c.setFillColor(red: 0.95, green: 0.97, blue: 1, alpha: intensity)
        c.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
        // Grow a short arc in both directions from each stationary star.
        if lock > 0 {
          let half = step * 0.5 * lock
          let lo = max(0, target - half)
          let hi = min(length, target + half)
          path.move(to: petal(j, lo))
          for d in stride(from: lo + 1, to: hi, by: 1) { path.addLine(to: petal(j, d)) }
          path.addLine(to: petal(j, hi))
        }
      }
      let power = rise * (1 - smooth((t - 6.91) / 0.35))
      c.saveGState()
      c.translateBy(x: head.x, y: head.y)
      let charge = smooth((t - 1.65) / 2.5) * (1 - progress)
      let size = 1 + 0.15 * charge + 0.035 * sparkle
      c.scaleBy(x: size, y: size)
      glow(8.5, 0.28 * power, 0.95)
      glow(4.3, 0.74 * power, 1)
      c.setFillColor(gray: 1, alpha: power)
      c.fillEllipse(in: CGRect(x: -2.55, y: -2.55, width: 5.1, height: 5.1))
      c.restoreGState()
    }
    if lock > 0 {
      c.saveGState()
      c.setShadow(
        offset: .zero, blur: 5 * s,
        color: NSColor(srgbRed: 0.8, green: 0.9, blue: 1, alpha: 0.32).cgColor)
      c.addPath(path)
      c.setLineWidth(3.7 + 7.5 * lock)
      c.setStrokeColor(gray: 1, alpha: min(1, lock * 3))
      c.strokePath()
      c.restoreGState()
    }
    c.scaleBy(x: 1 / scale, y: 1 / scale)
    let pulse = smooth((t - 9.43) / 0.62)
    glow(210 * s * pulse + burst * hypot(w, h) * 1.7, pulse, burst)
    glow(42 * s * pulse + burst * h, pulse, 0.86)
    c.setFillColor(gray: 1, alpha: smooth((t - 10.27) / 0.52))
    c.fill(CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
  }
}
let app = NSApplication.shared
let view = Bloom(frame: NSRect(x: 0, y: 0, width: 640, height: 360))
if CommandLine.arguments.contains("--gif") {
  let dest = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: "Preview.gif") as CFURL, "com.compuserve.gif" as CFString, frameCount,
    nil)!
  CGImageDestinationSetProperties(
    dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
  for i in 0..<frameCount {
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: 640, pixelsHigh: 360, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSColor(white: 0.13, alpha: 1).setFill()
    view.bounds.fill()
    view.t = Double(i) * playbackRate / 20
    view.draw(view.bounds)
    NSColor(srgbRed: 0.18, green: 0.22, blue: 0.32, alpha: smooth((view.t - 10.83) / 0.67))
      .setFill()
    view.bounds.fill()
    NSGraphicsContext.current = nil
    CGImageDestinationAddImage(
      dest, bitmap.cgImage!,
      [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]] as CFDictionary)
  }
  exit(CGImageDestinationFinalize(dest) ? 0 : 1)
}
app.setActivationPolicy(.accessory)
let panel = NSPanel(
  contentRect: view.bounds, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
  defer: false)
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = false
panel.ignoresMouseEvents = true
panel.hidesOnDeactivate = false
panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) + 4)
panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
panel.contentView = view
let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main!
panel.setFrame(screen.frame, display: false)
panel.orderFrontRegardless()
let start = CACurrentMediaTime()
let previewOnly = CommandLine.arguments.contains("--preview")
var finished = previewOnly
let coveredAt = 1.15 / playbackRate

func openChatGPT(background: Bool) {
  let config = NSWorkspace.OpenConfiguration()
  config.activates = !background
  config.createsNewApplicationInstance = false
  NSWorkspace.shared.openApplication(at: target, configuration: config) { running, error in
    DispatchQueue.main.asyncAfter(deadline: .now() + max(0, coveredAt - (CACurrentMediaTime() - start))) {
      if let error {
        panel.orderOut(nil)
        NSAlert(error: error).runModal()
        app.terminate(nil)
        return
      }
      if let running {
        if running.isHidden { running.unhide() }
        if !running.isActive {
          if #available(macOS 14, *) { app.yieldActivation(to: running) }
          running.activate(options: [])
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard !running.isActive, !running.isTerminated else { return }
            let reopen = Process()
            reopen.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            reopen.arguments = [target.path]
            try? reopen.run()
          }
        }
      }
      finished = true
    }
  }
}

if !previewOnly {
  // Cold starts load immediately. Reopen an existing window only behind opaque stars.
  let alreadyRunning = NSWorkspace.shared.runningApplications.contains {
    $0.bundleURL?.standardizedFileURL.path == target.standardizedFileURL.path
  }
  if alreadyRunning {
    DispatchQueue.main.asyncAfter(deadline: .now() + coveredAt) {
      openChatGPT(background: false)
    }
  } else {
    openChatGPT(background: true)
  }
}

let timer = Timer.scheduledTimer(withTimeInterval: 1 / 60, repeats: true) { timer in
  view.t = (CACurrentMediaTime() - start) * playbackRate
  panel.alphaValue = 1 - smooth((view.t - 10.83) / 0.67)
  view.needsDisplay = true
  if view.t >= duration {
    panel.orderOut(nil)
    if finished || view.t > 15 {
      timer.invalidate()
      app.terminate(nil)
    }
  }
}
app.run()
