# WakeLid

App de barra de menus para macOS que mantém o Mac acordado, inclusive com a tampa fechada. (antes chamado Acordado)

[English](README.md)

![Painel do WakeLid](preview/panel-light-lid-with-permission.png)

## Por que eu criei

Eu deixo o Mac trabalhando à noite (transcrição de reuniões, tradução, renderização de vídeo) e queria fechar a tampa e ir dormir.

Toda noite eu abria o Terminal e digitava `sudo pmset -a disablesleep 1`; no dia seguinte tinha que lembrar de voltar para `0`. Quando eu esquecia, o Mac ficava dias sem dormir.

Por isso fiz o WakeLid: um clique na barra de menus, com prazo para desligar sozinho e corte se a bateria ficar baixa. A senha é pedida uma vez só.

## Por que o caffeinate (e apps parecidos) não funcionam com a tampa fechada

- O `caffeinate` e apps como o KeepingYouAwake criam "power assertions" (`IOPMAssertion`, por exemplo `PreventUserIdleSystemSleep`). Segundo o `man caffeinate`, elas alteram o comportamento de sono do sistema, como impedir o sono por inatividade.
- Fechar a tampa não é inatividade: o macOS põe o Mac para dormir de qualquer jeito.
- O `caffeinate -s` só vale na tomada: o `man caffeinate` diz que essa assertion "is valid only when system is running on AC power".
- O modo "tampa fechada" oficial da Apple (closed-display ou clamshell mode) exige carregador, monitor externo e teclado/mouse externos. Isso vem da documentação de suporte da Apple, não dos manuais.
- A única chave que eu conheço que segura o Mac com a tampa fechada sem nada disso é `pmset -a disablesleep 1` (aparece como `SleepDisabled` em `pmset -g`), e ela exige administrador. É uma chave não documentada: o `man pmset` do macOS não menciona `disablesleep`, então ela pode mudar numa versão futura.
- O WakeLid usa os dois: assertion para "Manter acordado" (sem senha) e `disablesleep` para "Tampa fechada".

## Modos

- **Manter acordado**: mesmo efeito do `caffeinate`. Segura uma `IOPMAssertion` (`PreventUserIdleSystemSleep`, e opcionalmente a da tela), então não pede senha. Com a tampa fechada o Mac ainda dorme.
- **Tampa fechada**: liga/desliga `pmset -a disablesleep 1/0`, que mantém o Mac funcionando com a tampa fechada. Isso exige root; por isso, na primeira vez, o app pede a senha de administrador uma única vez para instalar uma regra mínima do sudoers (veja [Segurança](#segurança)). Depois disso, não pede mais senha. Você remove a regra quando quiser com **Remover permissão** no painel, ou à mão (abaixo).

Os dois modos aceitam prazo (de 5 min a 8 h, "até 07:00" ou sem limite).

## Desligamento automático

O WakeLid desliga os modos sozinho quando:

- o prazo escolhido termina;
- a bateria cai abaixo do limite (10-90%, padrão 20%) fora da tomada;
- o Modo de Pouca Energia é ativado.

As duas proteções podem ser desligadas no painel. Você recebe uma notificação quando algo é desligado automaticamente.

## Requisitos

- macOS 14 ou mais novo
- Apple Silicon (o script compila para `arm64-apple-macos14.0`; ajuste o `build.sh` para Intel)
- Xcode Command Line Tools (`swiftc`) para compilar

## Build

```bash
./test.sh                     # testes da lógica pura
./build.sh                    # compila, assina (ad hoc), instala em ~/Applications/WakeLid.app e abre
NO_INSTALL=1 ./build.sh       # só compila, em build-staging/
SIGN_IDENTITY="Meu Cert" ./build.sh   # assina com uma identidade de assinatura em vez de ad hoc
```

A interface é em inglês por padrão e também em português do Brasil (`Resources/*.lproj/Localizable.strings`); segue o idioma do sistema.

## Baixar

Baixe o `WakeLid-1.0.0.dmg` na [última versão](https://github.com/moisesfernandes2921/wakelid/releases/latest), abra e arraste o WakeLid para Aplicativos. Apple Silicon (arm64), macOS 14 ou mais novo. A primeira abertura precisa do passo abaixo.

## Instalando um app não assinado

O app não é notarizado. Se você baixou um build em vez de compilar, o macOS vai se recusar a abrir na primeira vez:

1. Tente abrir o WakeLid uma vez (vai ser bloqueado).
2. Abra **Ajustes do Sistema → Privacidade e Segurança**, role até a seção Segurança e clique em **Abrir Mesmo Assim** ao lado do WakeLid.
3. Confirme com a senha ou o Touch ID.

No macOS 15 ou mais novo, clique direito → Abrir não basta mais. Compilar no seu próprio Mac evita isso.

## Segurança

Você deve saber exatamente o que este app pede. A única coisa privilegiada que ele faz é instalar (e remover) um arquivo, `/etc/sudoers.d/wakelid`, com este conteúdo (aqui para o usuário `alice`):

```
alice ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1
```

Isso permite que o seu usuário rode, como root e sem senha, exatamente dois comandos: `/usr/bin/pmset -a disablesleep 0` e `/usr/bin/pmset -a disablesleep 1` (caminho absoluto, argumentos fixos; o sudo compara os argumentos exatamente). Nada mais ganha privilégio.

Como é instalado:

- O nome do usuário vem do usuário atual (`NSUserName()`) e é validado contra `[A-Za-z0-9._-]` (1 a 32 caracteres, sem começar por `-` ou `.`). Qualquer outra coisa aborta a instalação.
- A regra é gravada num arquivo temporário criado pelo `mktemp` (modo 0600) já como root, validada com `visudo -cf` e só então copiada com `install -m 0440 -o root -g wheel`. O arquivo fica com dono `root:wheel` e modo `0440`.
- A elevação usa o diálogo padrão de administrador do macOS (`osascript ... with administrator privileges`). O comando não tem texto controlado pelo usuário além do nome já validado.

Para remover, use **Remover permissão** no app, ou rode:

```bash
sudo rm /etc/sudoers.d/wakelid
sudo pmset -a disablesleep 0   # garante que o Mac volte a poder dormir
```

O código está em `src/Tampa.swift` e `src/Logic.swift`, com testes em `tests/main.swift`.

## Usando com a tampa fechada

Um MacBook fechado rodando com `disablesleep` esquenta, porque tem menos ventilação e continua trabalhando. Use na tomada, sobre uma superfície dura e plana, e nunca guarde o Mac na mochila enquanto estiver ligado. Desligue o modo quando terminar (o app também desliga com bateria baixa ou quando o prazo acaba).

## Licença

[MIT](LICENSE)
