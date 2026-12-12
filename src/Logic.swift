import Foundation

/// Duração escolhida no menu.
enum Duracao: Equatable {
    case minutos(Int)
    case amanha7h
    case indefinida
}

let limiteBateriaPadrao = 20

/// Texto da interface na língua do sistema (chave = texto em inglês; traduções em Resources/*.lproj/Localizable.strings).
func L(_ chave: String, _ args: CVarArg...) -> String {
    let f = Bundle.main.localizedString(forKey: chave, value: chave, table: nil)
    return args.isEmpty ? f : String(format: f, locale: Locale.current, arguments: args)
}

/// Prazo final (nil = até desligar). "amanha7h" = próximo 07:00 local (hoje se ainda for antes das 07:00).
func calcularPrazo(_ d: Duracao, agora: Date, calendario: Calendar = .current) -> Date? {
    switch d {
    case .indefinida: return nil
    case .minutos(let m): return agora.addingTimeInterval(TimeInterval(m * 60))
    case .amanha7h:
        let hoje7 = calendario.date(bySettingHour: 7, minute: 0, second: 0, of: agora) ?? agora
        if agora < hoje7 { return hoje7 }
        return calendario.date(byAdding: .day, value: 1, to: hoje7) ?? hoje7.addingTimeInterval(86400)
    }
}

/// Decide se o modo deve ser desligado: prazo vencido, bateria abaixo do limite fora da tomada (se a opção estiver ligada)
/// ou Modo de Pouca Energia ativo (se a opção estiver ligada).
func deveDesligar(prazo: Date?, agora: Date, bateria: Int?, naTomada: Bool, opcaoBateria: Bool,
                  limite: Int = limiteBateriaPadrao, poucaEnergia: Bool = false, opcaoPoucaEnergia: Bool = false) -> Bool {
    if let p = prazo, agora >= p { return true }
    if opcaoBateria, !naTomada, let b = bateria, b < limite { return true }
    if opcaoPoucaEnergia, poucaEnergia { return true }
    return false
}

extension Duracao {
    /// Chave estável para guardar a escolha em UserDefaults.
    var chave: String {
        switch self {
        case .indefinida: return "indef"
        case .amanha7h: return "7h"
        case .minutos(let m): return "m\(m)"
        }
    }
    init?(chave: String) {
        if chave == "indef" { self = .indefinida }
        else if chave == "7h" { self = .amanha7h }
        else if chave.hasPrefix("m"), let m = Int(chave.dropFirst()), m > 0 { self = .minutos(m) }
        else { return nil }
    }
}

/// "2h14 left", "4 min left". Arredonda para cima (o último minuto mostra "1 min").
func textoRestante(_ segundos: TimeInterval) -> String {
    let total = max(0, Int((segundos / 60).rounded(.up)))
    if total < 1 { return L("less than 1 min left") }
    if total < 60 { return L("%d min left", total) }
    return L("%dh%02d left", total / 60, total % 60)
}

/// Linha de contagem do cabeçalho: "2h14 left · until 22:30" ou "no limit".
func linhaContagem(ate: Date?, agora: Date, calendario: Calendar = .current) -> String {
    guard let t = ate else { return L("no limit") }
    return L("%@ · until %@", textoRestante(t.timeIntervalSince(agora)), formatarHora(t, calendario: calendario))
}

func formatarHora(_ d: Date, calendario: Calendar = .current) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.calendar = calendario
    f.timeZone = calendario.timeZone
    f.dateFormat = "HH:mm"
    return f.string(from: d)
}

/// Texto da linha de estado no topo do menu. A tampa fechada tem prioridade (é o modo mais forte).
func textoEstado(tampa: Bool, tampaAte: Date?, acordado: Bool, acordadoAte: Date?, calendario: Calendar = .current) -> String {
    if tampa {
        if let t = tampaAte { return L("Lid closed until %@", formatarHora(t, calendario: calendario)) }
        return L("Lid closed until turned off")
    }
    if acordado {
        if let t = acordadoAte { return L("Awake until %@", formatarHora(t, calendario: calendario)) }
        return L("Awake until turned off")
    }
    return L("Normal")
}

/// Lê "SleepDisabled" da saída de `pmset -g`.
func parseSleepDisabled(_ saida: String) -> Bool {
    for linha in saida.split(separator: "\n") {
        let partes = linha.split(whereSeparator: { $0 == " " || $0 == "\t" })
        if partes.count >= 2, partes[0] == "SleepDisabled" { return partes[1] == "1" }
    }
    return false
}

// MARK: permissão de administrador (regra do sudoers)

let arquivoSudoers = "/etc/sudoers.d/acordado"

/// Nome de usuário aceito na regra do sudoers: 1–32 caracteres de [A-Za-z0-9._-], sem começar por "-" ou ".".
/// (Maiúsculas são permitidas porque o macOS aceita nomes curtos assim; o sudoers diferencia maiúsculas.)
func usuarioSudoersValido(_ u: String) -> Bool {
    guard (1...32).contains(u.utf8.count), let primeiro = u.unicodeScalars.first, primeiro != "-", primeiro != ".", u != "ALL" else { return false }
    return u.unicodeScalars.allSatisfy { c in
        (c >= "a" && c <= "z") || (c >= "A" && c <= "Z") || (c >= "0" && c <= "9") || c == "." || c == "_" || c == "-"
    }
}

/// Única regra instalada: o usuário pode rodar, como root e sem senha, só estes dois comandos exatos.
func regraSudoers(usuario: String) -> String? {
    guard usuarioSudoersValido(usuario) else { return nil }
    return "\(usuario) ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1\n"
}

/// Comando de shell (rodado como root) que grava a regra num arquivo temporário criado pelo próprio root (mktemp, 0600),
/// valida com visudo e só então instala com dono root:wheel e modo 0440. Nada vem de arquivo gravável pelo usuário.
/// A regra só contém caracteres validados, então vai entre aspas simples sem escape adicional.
func comandoInstalarSudoers(regra: String) -> String? {
    guard regra.range(of: "'") == nil, regra.hasSuffix("\n"), !regra.dropLast().contains("\n") else { return nil }
    let corpo = String(regra.dropLast())
    return "T=$(/usr/bin/mktemp -t acordado) && /usr/bin/printf '%s\\n' '\(corpo)' > \"$T\" && /usr/sbin/visudo -cf \"$T\" && "
        + "/usr/bin/install -m 0440 -o root -g wheel \"$T\" \(arquivoSudoers); R=$?; /bin/rm -f \"$T\"; exit $R"
}

let comandoRemoverSudoers = "/bin/rm -f \(arquivoSudoers)"

/// Escapa texto para dentro de uma string literal do AppleScript ("...").
func escaparAppleScript(_ s: String) -> String {
    s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
}
