import AppKit

// Teste sem interface: cria a assertion por 5 s e sai (conferir com pmset -g assertions | grep Acordado)
if CommandLine.arguments.contains("--teste-assercao") {
    let a = Assercao()
    a.ligar(telaLigada: CommandLine.arguments.contains("--tela"))
    print("assertion criada: \(a.ativa)")
    Thread.sleep(forTimeInterval: 5)
    a.desligar()
    exit(0)
}

// Pré-visualização offline: só dados de exemplo; não toca em assertions, pmset, sudo nem defaults.
if let i = CommandLine.arguments.firstIndex(of: "--render-preview"), i + 1 < CommandLine.arguments.count {
    runPreview(dir: CommandLine.arguments[i + 1])
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
