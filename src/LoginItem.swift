import Foundation
import ServiceManagement

enum LoginItem {
    static let label = "io.github.moisesfernandes2921.acordado"
    static var plistURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(label).plist") }
    static var exePath: String { NSHomeDirectory() + "/Applications/Acordado.app/Contents/MacOS/Acordado" }

    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled || FileManager.default.fileExists(atPath: plistURL.path)
    }
    /// Texto descrevendo o método em uso (para log/relato).
    static var method: String {
        if SMAppService.mainApp.status == .enabled { return "SMAppService" }
        if FileManager.default.fileExists(atPath: plistURL.path) { return "LaunchAgent" }
        return "nenhum"
    }

    static func enable() {
        do {
            try SMAppService.mainApp.register()
            if SMAppService.mainApp.status == .enabled {
                log("Login item: SMAppService ativo"); removeAgent(); return
            }
            log("SMAppService status=\(SMAppService.mainApp.status.rawValue) (não efetivo); usando LaunchAgent")
            try? SMAppService.mainApp.unregister()
        } catch {
            log("SMAppService falhou (\(error.localizedDescription)); usando LaunchAgent")
        }
        writeAgent()
    }
    static func disable() {
        try? SMAppService.mainApp.unregister()
        removeAgent()
        log("Login item desativado")
    }
    private static func writeAgent() {
        let plist: [String: Any] = ["Label": label, "ProgramArguments": [exePath], "RunAtLoad": true, "KeepAlive": false]
        let dir = plistURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if (plist as NSDictionary).write(to: plistURL, atomically: true) { log("Login item: LaunchAgent gravado em \(plistURL.path)") }
        else { log("Falha ao gravar LaunchAgent") }
    }
    private static func removeAgent() { try? FileManager.default.removeItem(at: plistURL) }
}
