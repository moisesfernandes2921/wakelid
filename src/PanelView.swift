import SwiftUI

private enum Pal {
    static let green = Color(red: 0.20, green: 0.72, blue: 0.36)
    static let orange = Color(red: 0.98, green: 0.55, blue: 0.12)
    static let red = Color(red: 0.95, green: 0.27, blue: 0.24)
    static let teal = Color(red: 0.12, green: 0.62, blue: 0.78)
}

struct PanelView: View {
    @ObservedObject var m: PanelModel
    var body: some View {
        VStack(spacing: 12) {
            Header(m: m)
            AcordadoCard(m: m)
            TampaCard(m: m)
            ProtecoesCard(m: m)
            Footer(m: m)
        }
        .padding(16)
        .frame(width: 340)
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.primary.opacity(0.06)))
    }
}

private struct Nota: View {
    let texto: String
    init(_ t: String) { texto = t }
    var body: some View {
        Text(texto).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}

private struct Header: View {
    @ObservedObject var m: PanelModel
    var cor: Color { switch m.estado { case .normal: return .secondary; case .acordado: return Pal.orange; case .tampa: return Pal.teal } }
    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: m.icone)
                    .font(.system(size: 22, weight: .medium)).foregroundStyle(cor)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(cor.opacity(0.16)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.titulo).font(.system(size: 22, weight: .bold)).lineLimit(1)
                    Text(m.linhaEstado).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            if m.algumLigado {
                Button { m.enviar(.desligarTudo) } label: {
                    Text(L("Turn everything off")).font(.system(size: 12, weight: .semibold)).frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered).tint(Pal.red).controlSize(.regular)
            }
        }
        .padding(.top, 2)
    }
}

private struct Chips: View {
    let opcoes: [(String, Duracao)]
    let selecionada: Duracao
    let escolher: (Duracao) -> Void
    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(Array(opcoes.enumerated()), id: \.offset) { _, o in
                let sel = o.1 == selecionada
                Button { escolher(o.1) } label: {
                    Text(o.0).font(.system(size: 11.5, weight: sel ? .semibold : .regular))
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .foregroundStyle(sel ? Color.white : Color.primary)
                        .background(Capsule().fill(sel ? Color.accentColor : Color.primary.opacity(0.09)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Quebra de linha simples para os chips.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        var x: CGFloat = 0, y: CGFloat = 0, linha: CGFloat = 0
        let w = proposal.width ?? .infinity
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x > 0, x + t.width > w { x = 0; y += linha + spacing; linha = 0 }
            x += t.width + spacing; linha = max(linha, t.height)
        }
        return CGSize(width: proposal.width ?? x, height: y + linha)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, linha: CGFloat = 0
        for s in subviews {
            let t = s.sizeThatFits(.unspecified)
            if x > b.minX, x + t.width > b.maxX { x = b.minX; y += linha + spacing; linha = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(t))
            x += t.width + spacing; linha = max(linha, t.height)
        }
    }
}

private func opcoesTeste(_ base: [(String, Duracao)], _ teste: Int?) -> [(String, Duracao)] {
    guard let t = teste else { return base }
    return [("\(t) min test", .minutos(t))] + base
}

private struct CabecalhoCard: View {
    let titulo: String
    let icone: String
    let on: Binding<Bool>
    var body: some View {
        HStack {
            Label(titulo, systemImage: icone).font(.system(size: 13, weight: .semibold))
            Spacer()
            Toggle("", isOn: on).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }
    }
}

private struct AcordadoCard: View {
    @ObservedObject var m: PanelModel
    var body: some View {
        Card {
            CabecalhoCard(titulo: L("Keep awake"), icone: "cup.and.saucer.fill",
                          on: Binding(get: { m.acordadoOn }, set: { m.enviar(.acordado($0)) }))
            Chips(opcoes: opcoesTeste([("5 min", .minutos(5)), ("15 min", .minutos(15)), ("30 min", .minutos(30)), ("1 h", .minutos(60)),
                                       ("3 h", .minutos(180)), ("8 h", .minutos(480)), (L("No limit"), .indefinida)], m.teste),
                  selecionada: m.durAcordado) { m.enviar(.duracaoAcordado($0)) }
            Toggle(L("Let the display sleep"), isOn: Binding(get: { m.telaApagar }, set: { m.enviar(.telaApagar($0)) }))
                .toggleStyle(.checkbox).font(.system(size: 12))
            Nota(L("Same effect as caffeinate. With the lid closed, the Mac still sleeps."))
        }
    }
}

private struct TampaCard: View {
    @ObservedObject var m: PanelModel
    var body: some View {
        Card {
            CabecalhoCard(titulo: L("Lid closed"), icone: "laptopcomputer",
                          on: Binding(get: { m.tampaOn }, set: { m.enviar(.tampa($0)) }))
            Chips(opcoes: opcoesTeste([("1 h", .minutos(60)), ("3 h", .minutos(180)), (L("Until 07:00"), .amanha7h), (L("No limit"), .indefinida)], m.teste),
                  selecionada: m.durTampa) { m.enviar(.duracaoTampa($0)) }
            HStack {
                if m.permissao {
                    Label(L("Permission installed"), systemImage: "checkmark.seal.fill")
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(Pal.green)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(Pal.green.opacity(0.14)))
                } else {
                    Button(L("Install permission")) { m.enviar(.instalarPermissao) }.controlSize(.small)
                }
                Spacer()
                if m.permissao {
                    Button(L("Remove permission")) { m.enviar(.removerPermissao) }
                        .buttonStyle(.link).font(.system(size: 11))
                }
            }
            Nota(L("Use it plugged in and out of your bag."))
        }
    }
}

private struct ProtecoesCard: View {
    @ObservedObject var m: PanelModel
    var body: some View {
        Card {
            Label(L("Protections"), systemImage: "shield.lefthalf.filled").font(.system(size: 13, weight: .semibold))
            HStack {
                Text(L("Turn off when battery is below")).font(.system(size: 12)).lineLimit(1).minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text("\(m.limiteBateria)%").font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(m.bateriaOn ? Color.primary : Color.secondary)
                Toggle("", isOn: Binding(get: { m.bateriaOn }, set: { m.enviar(.bateria($0)) }))
                    .labelsHidden().toggleStyle(.switch).controlSize(.small)
            }
            Slider(value: Binding(get: { Double(m.limiteBateria) }, set: { m.enviar(.limiteBateria(Int($0))) }), in: 10...90, step: 5)
                .controlSize(.small).disabled(!m.bateriaOn)
            row(L("Turn off in Low Power Mode"), Binding(get: { m.poucaEnergiaOn }, set: { m.enviar(.poucaEnergia($0)) }))
            row(L("Open at login"), Binding(get: { m.loginOn }, set: { m.enviar(.login($0)) }))
        }
    }
    func row(_ t: String, _ b: Binding<Bool>) -> some View {
        HStack {
            Text(t).font(.system(size: 12)).lineLimit(1).minimumScaleFactor(0.85)
            Spacer(minLength: 4)
            Toggle("", isOn: b).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }
    }
}

private struct Footer: View {
    @ObservedObject var m: PanelModel
    var body: some View {
        HStack {
            Spacer()
            Button(L("Quit")) { m.enviar(.sair) }.controlSize(.small)
        }
        .padding(.horizontal, 2)
    }
}
