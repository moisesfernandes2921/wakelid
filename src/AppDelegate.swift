import AppKit
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate, NSWindowDelegate {
    var item: NSStatusItem!
    let popover = NSPopover()
    let model = PanelModel()
    let assercao = Assercao()
    let ud = UserDefaults.standard
    var timer: Timer?
    var relogio: Timer?
    let teste = Int(ProcessInfo.processInfo.environment["ACORDADO_TESTE_MINUTOS"] ?? "")

    // Cache do estado do sistema (pmset/sudo rodam processos; só relê ao abrir o painel, no vigia e após ações da tampa)
    var tampaCache = false
    var permissaoCache = false

    // Prazos persistidos (0 = sem prazo)
    var acordadoAte: Date? { get { dataUD("acordadoAte") } set { gravarUD("acordadoAte", newValue) } }
    var tampaAte: Date? { get { dataUD("tampaAte") } set { gravarUD("tampaAte", newValue) } }
    func dataUD(_ k: String) -> Date? { let v = ud.double(forKey: k); return v > 0 ? Date(timeIntervalSince1970: v) : nil }
    func gravarUD(_ k: String, _ d: Date?) { ud.set(d?.timeIntervalSince1970 ?? 0, forKey: k) }
    func boolUD(_ k: String, padrao: Bool) -> Bool { ud.object(forKey: k) == nil ? padrao : ud.bool(forKey: k) }
    var telaLigada: Bool { get { ud.bool(forKey: "telaLigada") } set { ud.set(newValue, forKey: "telaLigada") } }
    var desligarBateria: Bool { get { boolUD("desligarBateria", padrao: true) } set { ud.set(newValue, forKey: "desligarBateria") } }
    var desligarPoucaEnergia: Bool { get { boolUD("desligarPoucaEnergia", padrao: true) } set { ud.set(newValue, forKey: "desligarPoucaEnergia") } }
    var limiteBateria: Int {
        get { let v = ud.integer(forKey: "limiteBateria"); return v >= 10 && v <= 90 ? v : limiteBateriaPadrao }
        set { ud.set(newValue, forKey: "limiteBateria") }
    }
    func duracaoUD(_ k: String, _ padrao: Duracao) -> Duracao { ud.string(forKey: k).flatMap { Duracao(chave: $0) } ?? padrao }

    func applicationDidFinishLaunching(_ n: Notification) {
        log("Iniciado")
        // Depois de reiniciar, a assertion não existe mais
        acordadoAte = nil
        tampaCache = Tampa.lerAtivo()
        if tampaCache, let p = tampaAte, Date() >= p {
            log("Prazo da tampa vencido na abertura: desligando")
            Tampa.definir(false); tampaAte = nil; tampaCache = Tampa.lerAtivo()
        }
        if !tampaCache { tampaAte = nil }
        permissaoCache = Tampa.permissaoInstalada

        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(alternarPainel(_:))

        model.teste = teste
        model.onAcao = { [weak self] a in self?.tratar(a) }
        let host = NSHostingController(rootView: PanelView(m: model))
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, e in log("Notificações: \(ok) \(e?.localizedDescription ?? "")") }
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.vigiar() }
        NotificationCenter.default.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in self?.vigiar() }
        sincronizar()
    }


    // MARK: reabrir pelo Spotlight/Finder (o ícone pode estar atrás do notch)
    var painelFlutuante: NSPanel?
    var statusItemVisivel: Bool {
        guard let w = item?.button?.window else { return false }
        guard w.occlusionState.contains(.visible) else { return false }
        return NSScreen.screens.contains { $0.frame.intersects(w.frame) }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        log("Reaberto (Spotlight/Finder); ícone visível: \(statusItemVisivel)")
        mostrarPainelReaberto()
        return true
    }
    func mostrarPainelReaberto() {
        if statusItemVisivel, let b = item.button {
            painelFlutuante?.orderOut(nil)
            if !popover.isShown {
                lerSistema(); sincronizar()
                popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
            }
            NSApp.activate(ignoringOtherApps: true)
            popover.contentViewController?.view.window?.makeKey()
            return
        }
        // Fallback (ícone escondido pelo notch): o mesmo PanelView numa janela flutuante no centro da tela principal
        if popover.isShown { popover.performClose(nil) }
        if painelFlutuante == nil {
            let p = NSPanel(contentViewController: NSHostingController(rootView: PanelView(m: model)))
            p.title = "Acordado"
            p.styleMask = [.titled, .closable, .miniaturizable]
            p.level = .floating
            p.isReleasedWhenClosed = false
            p.hidesOnDeactivate = false
            p.delegate = self
            painelFlutuante = p
        }
        lerSistema(); sincronizar()
        if relogio == nil {
            relogio = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.model.agora = Date() }
        }
        if let p = painelFlutuante {
            if let s = NSScreen.main {
                let f = s.visibleFrame, t = p.frame.size
                p.setFrameOrigin(NSPoint(x: f.midX - t.width / 2, y: f.midY - t.height / 2))
            }
            p.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }
    func windowWillClose(_ n: Notification) {
        if (n.object as? NSPanel) === painelFlutuante && !popover.isShown { relogio?.invalidate(); relogio = nil }
    }

    // MARK: painel
    @objc func alternarPainel(_ sender: Any?) {
        guard let b = item.button else { return }
        if popover.isShown { popover.performClose(sender); return }
        lerSistema(); sincronizar()
        popover.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
    }
    func popoverWillShow(_ n: Notification) {
        relogio = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.model.agora = Date() }
    }
    func popoverDidClose(_ n: Notification) { relogio?.invalidate(); relogio = nil }

    func lerSistema() { tampaCache = Tampa.lerAtivo(); permissaoCache = Tampa.permissaoInstalada }

    /// Copia o estado atual (cache + defaults) para o modelo e atualiza o ícone. Não executa processos.
    func sincronizar() {
        model.acordadoOn = assercao.ativa
        model.acordadoAte = acordadoAte
        model.tampaOn = tampaCache
        model.tampaAte = tampaAte
        model.permissao = permissaoCache
        model.durAcordado = duracaoUD("durAcordado", .minutos(60))
        model.durTampa = duracaoUD("durTampa", .minutos(60))
        model.telaApagar = !telaLigada
        model.bateriaOn = desligarBateria
        model.limiteBateria = limiteBateria
        model.poucaEnergiaOn = desligarPoucaEnergia
        model.loginOn = LoginItem.isEnabled
        model.agora = Date()
        atualizarIcone()
    }

    func atualizarIcone() {
        let nome = tampaCache ? "laptopcomputer" : (assercao.ativa ? "cup.and.saucer.fill" : "cup.and.saucer")
        let img = NSImage(systemSymbolName: nome, accessibilityDescription: "Acordado")
        img?.isTemplate = true
        item.button?.image = img
    }

    func tratar(_ a: PanelModel.Acao) {
        switch a {
        case .acordado(let on):
            if on { ligarAcordado(duracaoUD("durAcordado", .minutos(60))) } else { desligarAcordado() }
        case .duracaoAcordado(let d):
            ud.set(d.chave, forKey: "durAcordado")
            if assercao.ativa { ligarAcordado(d) }
        case .telaApagar(let apagar):
            telaLigada = !apagar
            if assercao.ativa { assercao.ligar(telaLigada: telaLigada) }
        case .tampa(let on):
            if on { ligarTampa(duracaoUD("durTampa", .minutos(60))) } else { desligarTampa() }
        case .duracaoTampa(let d):
            ud.set(d.chave, forKey: "durTampa")
            if tampaCache { tampaAte = calcularPrazo(d, agora: Date()) }
        case .instalarPermissao: _ = garantirPermissao()
        case .removerPermissao: removerPermissao()
        case .desligarTudo: desligarTudo()
        case .bateria(let on): desligarBateria = on
        case .limiteBateria(let v): limiteBateria = v
        case .poucaEnergia(let on): desligarPoucaEnergia = on
        case .login(let on): on ? LoginItem.enable() : LoginItem.disable()
        case .sair: sair(); return
        }
        sincronizar()
    }

    // MARK: vigia
    func vigiar() {
        let agora = Date()
        let b = Bateria.ler()
        lerSistema()
        let tampa = tampaCache
        if assercao.ativa || tampa {
            let pouca = ProcessInfo.processInfo.isLowPowerModeEnabled
            if deveDesligar(prazo: nil, agora: agora, bateria: nil, naTomada: true, opcaoBateria: false, poucaEnergia: pouca, opcaoPoucaEnergia: desligarPoucaEnergia) {
                desligarTudo()
                notificar(L("Low Power Mode is on"), L("I turned off awake mode to save battery."))
                sincronizar(); return
            }
            if deveDesligar(prazo: nil, agora: agora, bateria: b.percentual, naTomada: b.naTomada, opcaoBateria: desligarBateria, limite: limiteBateria) {
                desligarTudo()
                notificar(L("Battery below %d%%", limiteBateria), L("I turned off awake mode to protect your Mac."))
                sincronizar(); return
            }
        }
        if assercao.ativa, deveDesligar(prazo: acordadoAte, agora: agora, bateria: nil, naTomada: true, opcaoBateria: false) {
            desligarAcordado(); notificar(L("Awake time is over"), L("Time is up and your Mac is back to normal."))
        }
        if tampa, deveDesligar(prazo: tampaAte, agora: agora, bateria: nil, naTomada: true, opcaoBateria: false) {
            desligarTampa(); notificar(L("Lid-closed time is over"), L("Time is up and your Mac is back to normal."))
        }
        sincronizar()
    }

    func notificar(_ titulo: String, _ texto: String) {
        log("Aviso: \(titulo) - \(texto)")
        let c = UNMutableNotificationContent(); c.title = titulo; c.body = texto
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil)) { e in
            if let e = e { log("Notificação indisponível: \(e.localizedDescription)") }
        }
    }

    // MARK: ações
    func ligarAcordado(_ d: Duracao) {
        assercao.ligar(telaLigada: telaLigada)
        acordadoAte = calcularPrazo(d, agora: Date())
    }
    func desligarAcordado() { assercao.desligar(); acordadoAte = nil }
    func desligarTampa() {
        guard tampaCache else { tampaAte = nil; return }
        tampaCache = Tampa.definir(false) ? false : Tampa.lerAtivo()
        if !tampaCache { tampaAte = nil }
    }
    func desligarTudo() { desligarAcordado(); desligarTampa(); sincronizar() }

    /// Explica e instala a regra do sudoers se ainda não existir. true = permissão disponível.
    func garantirPermissao() -> Bool {
        if permissaoCache { return true }
        popover.performClose(nil)
        let a = NSAlert()
        a.messageText = L("Administrator permission")
        a.informativeText = L("To avoid asking for your password every time, I will install a permission that covers only this command (pmset disablesleep). macOS will ask for your password once.")
        a.addButton(withTitle: L("Install")); a.addButton(withTitle: L("Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        guard a.runModal() == .alertFirstButtonReturn else { return false }
        guard Tampa.instalarPermissao() else { aviso(L("Could not install the permission.")); return false }
        permissaoCache = true
        return true
    }

    func ligarTampa(_ d: Duracao) {
        guard garantirPermissao() else { return }
        guard Tampa.definir(true) else { aviso(L("Could not turn on lid-closed mode.")); lerSistema(); return }
        tampaCache = true
        tampaAte = calcularPrazo(d, agora: Date())
    }

    func removerPermissao() {
        popover.performClose(nil)
        if tampaCache { desligarTampa() }
        if !Tampa.removerPermissao() { aviso(L("Could not remove the permission.")) }
        lerSistema()
    }

    func aviso(_ t: String) {
        let a = NSAlert(); a.messageText = t; NSApp.activate(ignoringOtherApps: true); a.runModal()
    }

    func sair() {
        popover.performClose(nil)
        if tampaCache {
            let a = NSAlert()
            a.messageText = L("Lid-closed mode is on")
            a.informativeText = L("Turn it off before quitting?")
            a.addButton(withTitle: L("Turn off and quit")); a.addButton(withTitle: L("Quit without turning off")); a.addButton(withTitle: L("Cancel"))
            NSApp.activate(ignoringOtherApps: true)
            switch a.runModal() {
            case .alertFirstButtonReturn: desligarTudo()
            case .alertSecondButtonReturn: break
            default: return
            }
        }
        NSApp.terminate(nil)
    }
}
