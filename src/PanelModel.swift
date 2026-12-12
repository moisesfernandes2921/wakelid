import Foundation

/// Estado mostrado no painel + ações enviadas ao AppDelegate. Sem I/O: o preview usa só dados de exemplo.
final class PanelModel: ObservableObject {
    enum Acao {
        case acordado(Bool), duracaoAcordado(Duracao), telaApagar(Bool)
        case tampa(Bool), duracaoTampa(Duracao), instalarPermissao, removerPermissao
        case desligarTudo
        case bateria(Bool), limiteBateria(Int), poucaEnergia(Bool), login(Bool)
        case sair
    }

    @Published var acordadoOn = false
    @Published var acordadoAte: Date?
    @Published var tampaOn = false
    @Published var tampaAte: Date?
    @Published var permissao = false
    @Published var durAcordado: Duracao = .minutos(60)
    @Published var durTampa: Duracao = .minutos(60)
    @Published var telaApagar = true
    @Published var bateriaOn = true
    @Published var limiteBateria = limiteBateriaPadrao
    @Published var poucaEnergiaOn = true
    @Published var loginOn = false
    @Published var agora = Date()

    /// Minutos do chip oculto de teste (ACORDADO_TESTE_MINUTOS).
    var teste: Int?
    var onAcao: ((Acao) -> Void)?
    var calendario = Calendar.current

    func enviar(_ a: Acao) { onAcao?(a) }

    enum Estado { case normal, acordado, tampa }
    /// Tampa fechada tem prioridade (é o modo mais forte).
    var estado: Estado { tampaOn ? .tampa : (acordadoOn ? .acordado : .normal) }
    var algumLigado: Bool { tampaOn || acordadoOn }

    var titulo: String {
        switch estado { case .normal: return L("Normal"); case .acordado: return L("Awake"); case .tampa: return L("Lid closed") }
    }
    var icone: String {
        switch estado { case .normal: return "cup.and.saucer"; case .acordado: return "cup.and.saucer.fill"; case .tampa: return "laptopcomputer" }
    }
    var linhaEstado: String {
        switch estado {
        case .normal: return L("Your Mac sleeps normally")
        case .acordado: return linhaContagem(ate: acordadoAte, agora: agora, calendario: calendario)
        case .tampa: return linhaContagem(ate: tampaAte, agora: agora, calendario: calendario)
        }
    }

    /// Dados de exemplo para --render-preview.
    static func exemplo(_ v: String) -> PanelModel {
        let m = PanelModel()
        var c = Calendar.current; c.timeZone = .current
        let agora = c.date(bySettingHour: 20, minute: 16, second: 0, of: Date()) ?? Date()
        m.agora = agora; m.calendario = c
        switch v {
        case "acordado":
            m.acordadoOn = true; m.acordadoAte = agora.addingTimeInterval(134 * 60); m.durAcordado = .minutos(180)
            m.telaApagar = false; m.permissao = true
        case "tampa-sem-permissao":
            m.tampaOn = false; m.durTampa = .amanha7h; m.permissao = false
        case "tampa-com-permissao":
            m.tampaOn = true; m.tampaAte = calcularPrazo(.amanha7h, agora: agora, calendario: c); m.durTampa = .amanha7h
            m.permissao = true; m.limiteBateria = 30
        default: break
        }
        return m
    }
}
