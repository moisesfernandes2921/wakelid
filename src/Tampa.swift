import Foundation
import AppKit

/// Modo "tampa fechada": pmset disablesleep via sudo -n (regra em /etc/sudoers.d/acordado).
enum Tampa {
    @discardableResult
    static func executar(_ caminho: String, _ args: [String]) -> (codigo: Int32, saida: String) {
        let p = Process(); p.executableURL = URL(fileURLWithPath: caminho); p.arguments = args
        let pipe = Pipe(); p.standardOutput = pipe; p.standardError = pipe
        do { try p.run() } catch { return (-1, "\(error)") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    static func lerAtivo() -> Bool {
        parseSleepDisabled(executar("/usr/bin/pmset", ["-g"]).saida)
    }

    static var permissaoInstalada: Bool {
        executar("/usr/bin/sudo", ["-n", "-l", "/usr/bin/pmset", "-a", "disablesleep", "0"]).codigo == 0
    }

    @discardableResult
    static func definir(_ ligar: Bool) -> Bool {
        let r = executar("/usr/bin/sudo", ["-n", "/usr/bin/pmset", "-a", "disablesleep", ligar ? "1" : "0"])
        log("disablesleep \(ligar ? 1 : 0): código \(r.codigo) \(r.saida.trimmingCharacters(in: .whitespacesAndNewlines))")
        return r.codigo == 0 && lerAtivo() == ligar
    }

    private static func rodarAdmin(_ shell: String) -> Bool {
        var erro: NSDictionary?
        let script = NSAppleScript(source: "do shell script \"\(escaparAppleScript(shell))\" with administrator privileges")
        _ = script?.executeAndReturnError(&erro)
        if let e = erro { log("Admin falhou: \(e)"); return false }
        return true
    }

    /// Só chamar depois de o usuário clicar e ver a explicação.
    static func instalarPermissao() -> Bool {
        guard let regra = regraSudoers(usuario: NSUserName()), let cmd = comandoInstalarSudoers(regra: regra) else {
            log("Nome de usuário não aceito para a regra do sudoers"); return false
        }
        let ok = rodarAdmin(cmd)
        log("Instalação da permissão: \(ok)")
        return ok && permissaoInstalada
    }

    static func removerPermissao() -> Bool {
        let ok = rodarAdmin(comandoRemoverSudoers)
        log("Remoção da permissão: \(ok)")
        return ok
    }
}
