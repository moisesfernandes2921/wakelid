import Foundation

var falhas = 0, total = 0
func eq<T: Equatable>(_ a: T, _ b: T, _ nome: String, line: Int = #line) {
    total += 1
    if a != b { falhas += 1; print("FALHOU (linha \(line)): \(nome): obtido \(a), esperado \(b)") }
}
func grupo(_ n: String) { print("• \(n)") }

var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
func data(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int) -> Date {
    cal.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
}

grupo("prazo até 07:00")
eq(calcularPrazo(.amanha7h, agora: data(2026, 12, 9, 23, 30), calendario: cal), data(2026, 12, 10, 7, 0), "depois da meia-noite anterior: 23:30 -> amanhã 07:00")
eq(calcularPrazo(.amanha7h, agora: data(2026, 12, 10, 0, 30), calendario: cal), data(2026, 12, 10, 7, 0), "00:30 -> hoje 07:00")
eq(calcularPrazo(.amanha7h, agora: data(2026, 12, 10, 6, 59), calendario: cal), data(2026, 12, 10, 7, 0), "06:59 -> hoje 07:00")
eq(calcularPrazo(.amanha7h, agora: data(2026, 12, 10, 7, 0), calendario: cal), data(2026, 12, 11, 7, 0), "07:00 exato -> amanhã")
eq(calcularPrazo(.amanha7h, agora: data(2026, 12, 31, 20, 0), calendario: cal), data(2027, 1, 1, 7, 0), "virada de ano")
eq(calcularPrazo(.minutos(60), agora: data(2026, 12, 9, 10, 0), calendario: cal), data(2026, 12, 9, 11, 0), "1 hora")
eq(calcularPrazo(.minutos(2), agora: data(2026, 12, 9, 10, 0), calendario: cal), data(2026, 12, 9, 10, 2), "2 min")
eq(calcularPrazo(.indefinida, agora: Date(), calendario: cal), nil, "indefinida sem prazo")

grupo("deveDesligar")
let agora = data(2026, 12, 9, 12, 0)
eq(deveDesligar(prazo: agora.addingTimeInterval(-1), agora: agora, bateria: 90, naTomada: true, opcaoBateria: true), true, "prazo vencido")
eq(deveDesligar(prazo: agora, agora: agora, bateria: 90, naTomada: true, opcaoBateria: true), true, "prazo igual a agora")
eq(deveDesligar(prazo: agora.addingTimeInterval(60), agora: agora, bateria: 90, naTomada: false, opcaoBateria: true), false, "prazo futuro, bateria boa")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 90, naTomada: false, opcaoBateria: true), false, "sem prazo, bateria boa")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 19, naTomada: false, opcaoBateria: true), true, "19% fora da tomada desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 19, naTomada: true, opcaoBateria: true), false, "19% na tomada não desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 19, naTomada: false, opcaoBateria: false), false, "19% com opção desligada")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 20, naTomada: false, opcaoBateria: true), false, "20% não desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: nil, naTomada: false, opcaoBateria: true), false, "sem bateria")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 45, naTomada: false, opcaoBateria: true, limite: 50), true, "45% com limite 50 desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 50, naTomada: false, opcaoBateria: true, limite: 50), false, "50% com limite 50 não desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 15, naTomada: false, opcaoBateria: true, limite: 10), false, "15% com limite 10 não desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 90, naTomada: true, opcaoBateria: true, poucaEnergia: true, opcaoPoucaEnergia: true), true, "pouca energia ligada desliga")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 90, naTomada: true, opcaoBateria: true, poucaEnergia: true, opcaoPoucaEnergia: false), false, "pouca energia com opção desligada")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 90, naTomada: true, opcaoBateria: true, poucaEnergia: false, opcaoPoucaEnergia: true), false, "pouca energia inativa")
eq(deveDesligar(prazo: nil, agora: agora, bateria: 90, naTomada: false, opcaoBateria: false, poucaEnergia: true, opcaoPoucaEnergia: true), true, "pouca energia independe da opção de bateria")

grupo("contagem regressiva")
eq(textoRestante(134 * 60), "2h14 left", "2h14")
eq(textoRestante(120 * 60), "2h00 left", "2h00 exato")
eq(textoRestante(60 * 60), "1h00 left", "1h exato")
eq(textoRestante(59 * 60), "59 min left", "59 min")
eq(textoRestante(4 * 60), "4 min left", "4 min")
eq(textoRestante(4 * 60 - 30), "4 min left", "3m30 arredonda para cima")
eq(textoRestante(10), "1 min left", "10 s mostra 1 min")
eq(textoRestante(0), "less than 1 min left", "zero")
eq(textoRestante(-5), "less than 1 min left", "negativo")
let ag = data(2026, 12, 9, 20, 16)
eq(linhaContagem(ate: data(2026, 12, 9, 22, 30), agora: ag, calendario: cal), "2h14 left · until 22:30", "linha com prazo")
eq(linhaContagem(ate: nil, agora: ag, calendario: cal), "no limit", "linha sem limite")

grupo("chave de duração")
for d in [Duracao.minutos(5), .minutos(480), .amanha7h, .indefinida] { eq(Duracao(chave: d.chave), d, "ida e volta \(d.chave)") }
eq(Duracao(chave: "lixo"), nil, "chave inválida")
eq(Duracao(chave: "m0"), nil, "m0 inválida")

grupo("texto do estado")
eq(textoEstado(tampa: false, tampaAte: nil, acordado: false, acordadoAte: nil, calendario: cal), "Normal", "normal")
eq(textoEstado(tampa: false, tampaAte: nil, acordado: true, acordadoAte: data(2026, 12, 9, 14, 30), calendario: cal), "Awake until 14:30", "acordado")
eq(textoEstado(tampa: true, tampaAte: data(2026, 12, 10, 7, 0), acordado: false, acordadoAte: nil, calendario: cal), "Lid closed until 07:00", "tampa")
eq(textoEstado(tampa: true, tampaAte: nil, acordado: false, acordadoAte: nil, calendario: cal), "Lid closed until turned off", "tampa sem prazo")
eq(textoEstado(tampa: true, tampaAte: data(2026, 12, 10, 7, 0), acordado: true, acordadoAte: data(2026, 12, 9, 14, 30), calendario: cal), "Lid closed until 07:00", "tampa tem prioridade")
eq(textoEstado(tampa: false, tampaAte: nil, acordado: true, acordadoAte: nil, calendario: cal), "Awake until turned off", "acordado sem prazo")

grupo("parse SleepDisabled")
eq(parseSleepDisabled("System-wide power settings:\n SleepDisabled\t\t1\nCurrently in use:\n sleep 1\n"), true, "ligado")
eq(parseSleepDisabled("Currently in use:\n SleepDisabled         0\n"), false, "desligado")
eq(parseSleepDisabled("Currently in use:\n sleep 1\n"), false, "ausente")

grupo("regra do sudoers")
let regraOk = "alice ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1\n"
eq(regraSudoers(usuario: "alice"), regraOk, "regra exata, só pmset com argumentos fixos")
eq(regraSudoers(usuario: "john.doe_2-x"), "john.doe_2-x" + regraOk.dropFirst(5), "usuário com . _ -")
eq(regraSudoers(usuario: "John"), "John" + regraOk.dropFirst(5), "maiúsculas aceitas")
for ruim in ["", "-x", ".x", "a b", "a\nb", "a;b", "a'b", "a\"b", "a$b", "a`b", "a#b", "a,b", "a:b", "a\\b", "%wheel", "ALL", "a\tb", "ação", "a/b", "!a", String(repeating: "a", count: 33)] {
    eq(regraSudoers(usuario: ruim), nil, "usuário rejeitado: \(ruim.debugDescription)")
}
eq(usuarioSudoersValido(String(repeating: "a", count: 32)), true, "32 caracteres")
let cmd = comandoInstalarSudoers(regra: regraOk) ?? ""
eq(cmd.contains("/usr/bin/mktemp"), true, "temporário criado por mktemp")
eq(cmd.contains("/usr/sbin/visudo -cf \"$T\" && /usr/bin/install -m 0440 -o root -g wheel \"$T\" /etc/sudoers.d/acordado"), true, "visudo antes de install 0440 root:wheel")
eq(cmd.contains("/tmp/") || cmd.contains(NSTemporaryDirectory()), false, "sem caminho previsível")
eq(comandoInstalarSudoers(regra: "a'b ALL=(root) NOPASSWD: x\n"), nil, "aspas simples recusadas")
eq(comandoInstalarSudoers(regra: "a ALL=(root) NOPASSWD: x\nb ALL=(ALL) NOPASSWD: ALL\n"), nil, "regra de várias linhas recusada")
eq(comandoRemoverSudoers, "/bin/rm -f /etc/sudoers.d/acordado", "remoção só desse arquivo")
eq(escaparAppleScript("a\"b\\c"), "a\\\"b\\\\c", "escape do AppleScript")

// Roda o shell de verdade (sem root): confere que o printf do comando gera exatamente a regra, e que o visudo aceita a regra.
let tmp = NSTemporaryDirectory() + "acordado-teste-\(getpid())"
defer { try? FileManager.default.removeItem(atPath: tmp) }
func sh(_ c: String) -> (Int32, String) {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", c]
    let pipe = Pipe(); p.standardOutput = pipe; p.standardError = pipe
    try? p.run(); let d = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
    return (p.terminationStatus, String(decoding: d, as: UTF8.self))
}
let trecho = cmd.components(separatedBy: " > ").first!.components(separatedBy: " && ").last!
eq(sh("T=\(tmp); \(trecho) > $T; cat $T").1, regraOk, "o printf do comando grava a regra exata")
let v = sh("/usr/sbin/visudo -cf \(tmp)")
if v.0 == 0 { eq(true, true, "visudo aceita a regra") } else { print("  (visudo não rodou sem root: \(v.1.trimmingCharacters(in: .whitespacesAndNewlines)))") }
try? "alice ALL=(root) NOPASSWD: ALL ALL ALL\n".write(toFile: tmp, atomically: true, encoding: .utf8)
eq(sh("/usr/sbin/visudo -cf \(tmp)").0 != 0, true, "visudo rejeita regra malformada")

print("\(total - falhas)/\(total) ok")
exit(falhas == 0 ? 0 : 1)
