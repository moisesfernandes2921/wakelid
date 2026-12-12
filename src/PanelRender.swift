import SwiftUI
import AppKit

/// Renderiza o painel em PNG (NSHostingView + cacheDisplay para os controles nativos aparecerem).
func renderPanelPNG(model: PanelModel, dark: Bool, to url: URL) -> Bool {
    let bg = dark ? Color(white: 0.17) : Color(white: 0.95)
    let host = NSHostingView(rootView: PanelView(m: model).background(bg))
    host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
    let size = host.fittingSize
    host.frame = NSRect(origin: .zero, size: size)
    let win = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
    win.appearance = host.appearance
    win.contentView = host
    host.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.4))
    host.layoutSubtreeIfNeeded()
    guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return false }
    host.cacheDisplay(in: host.bounds, to: rep)
    guard let png = rep.representation(using: .png, properties: [:]) else { return false }
    do { try png.write(to: url); return true } catch { return false }
}

/// `Acordado --render-preview <pasta>`: só dados de exemplo; não toca em assertions, pmset, sudo nem defaults.
func runPreview(dir: String) {
    _ = NSApplication.shared
    NSApp.setActivationPolicy(.prohibited)
    let d = URL(fileURLWithPath: dir, isDirectory: true)
    try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    for (nome, chave) in [("normal", "normal"), ("awake", "acordado"), ("lid-without-permission", "tampa-sem-permissao"), ("lid-with-permission", "tampa-com-permissao")] {
        for (tema, dark) in [("light", false), ("dark", true)] {
            let u = d.appendingPathComponent("panel-\(tema)-\(nome).png")
            print(renderPanelPNG(model: PanelModel.exemplo(chave), dark: dark, to: u) ? "ok  \(u.path)" : "ERRO \(u.path)")
        }
    }
}
