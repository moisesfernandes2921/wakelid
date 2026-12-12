// Ícone do Acordado (1024 px): squircle âmbar→marrom com xícara de café em traço branco.
// Uso: swiftc gerar_icone.swift -o /tmp/gi && /tmp/gi saida-1024.png
import AppKit
let S: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let inset: CGFloat = 100, r: CGFloat = 185
let caixa = NSRect(x: inset, y: inset, width: S - 2*inset, height: S - 2*inset)
let forma = NSBezierPath(roundedRect: caixa, xRadius: r, yRadius: r)
NSGraphicsContext.current?.saveGraphicsState()
let sombra = NSShadow(); sombra.shadowBlurRadius = 24; sombra.shadowOffset = NSSize(width: 0, height: -10)
sombra.shadowColor = NSColor.black.withAlphaComponent(0.35); sombra.set()
NSColor.black.setFill(); forma.fill()
NSGraphicsContext.current?.restoreGraphicsState()
NSGradient(colors: [NSColor(srgbRed: 0.98, green: 0.69, blue: 0.22, alpha: 1),
                    NSColor(srgbRed: 0.45, green: 0.22, blue: 0.09, alpha: 1)])!.draw(in: forma, angle: -90)
NSGradient(colors: [NSColor(srgbRed: 1, green: 0.9, blue: 0.6, alpha: 0.35), .clear])!
    .draw(in: NSBezierPath(roundedRect: caixa, xRadius: r, yRadius: r), relativeCenterPosition: NSPoint(x: 0, y: 0.9))
let lw: CGFloat = 38
NSColor.white.setStroke()
func traco(_ p: NSBezierPath) { p.lineWidth = lw; p.lineCapStyle = .round; p.lineJoinStyle = .round; p.stroke() }
let cx: CGFloat = 480, topo: CGFloat = 560, base: CGFloat = 330, meia: CGFloat = 175
let corpo = NSBezierPath()
corpo.move(to: NSPoint(x: cx - meia, y: topo))
corpo.line(to: NSPoint(x: cx - meia, y: base + 90))
corpo.curve(to: NSPoint(x: cx - meia + 90, y: base), controlPoint1: NSPoint(x: cx - meia, y: base + 40), controlPoint2: NSPoint(x: cx - meia + 40, y: base))
corpo.line(to: NSPoint(x: cx + meia - 90, y: base))
corpo.curve(to: NSPoint(x: cx + meia, y: base + 90), controlPoint1: NSPoint(x: cx + meia - 40, y: base), controlPoint2: NSPoint(x: cx + meia, y: base + 40))
corpo.line(to: NSPoint(x: cx + meia, y: topo))
corpo.close(); traco(corpo)
let alca = NSBezierPath()
alca.move(to: NSPoint(x: cx + meia, y: topo - 30))
alca.curve(to: NSPoint(x: cx + meia, y: base + 70), controlPoint1: NSPoint(x: cx + meia + 150, y: topo - 30), controlPoint2: NSPoint(x: cx + meia + 150, y: base + 70))
traco(alca)
for dx in [-80.0, 0.0, 80.0] {
    let v = NSBezierPath(); let x = cx + CGFloat(dx)
    v.move(to: NSPoint(x: x, y: topo + 50))
    v.curve(to: NSPoint(x: x, y: topo + 170), controlPoint1: NSPoint(x: x - 40, y: topo + 90), controlPoint2: NSPoint(x: x + 40, y: topo + 130))
    traco(v)
}
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
