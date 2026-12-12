import Foundation
import IOKit.pwr_mgt

/// Modo "Manter acordado": assertions de energia (mesmo mecanismo do caffeinate), sem senha.
final class Assercao {
    private var sistemaID: IOPMAssertionID = 0
    private var telaID: IOPMAssertionID = 0
    var ativa: Bool { sistemaID != 0 }

    func ligar(telaLigada: Bool) {
        desligar()
        let nome = "Acordado" as CFString
        let r = IOPMAssertionCreateWithName("PreventUserIdleSystemSleep" as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), nome, &sistemaID)
        if r != kIOReturnSuccess { log("Falha ao criar assertion de sistema: \(r)"); sistemaID = 0; return }
        if telaLigada {
            let r2 = IOPMAssertionCreateWithName("PreventUserIdleDisplaySleep" as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), nome, &telaID)
            if r2 != kIOReturnSuccess { log("Falha ao criar assertion de tela: \(r2)"); telaID = 0 }
        }
        log("Assertion criada (tela: \(telaLigada))")
    }

    func desligar() {
        if sistemaID != 0 { IOPMAssertionRelease(sistemaID); sistemaID = 0 }
        if telaID != 0 { IOPMAssertionRelease(telaID); telaID = 0 }
    }
}
