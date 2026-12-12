# Acordado

[English](README.md)

App de barra de menus para macOS que mantém o Mac acordado, inclusive com a tampa fechada.

## Por que existe

Eu deixo o Mac trabalhando à noite: transcrição, tradução, renderização de vídeo. E queria fechar a tampa e ir dormir.

Os apps de "manter acordado" que eu usava, como o caffeinate da Apple e o KeepingYouAwake, seguram o Mac com a tampa aberta, mas quando a tampa fecha ele dorme do mesmo jeito. A única chave que segura de verdade é `pmset disablesleep`, que exige administrador. Então toda noite eu abria o terminal, digitava `sudo pmset -a disablesleep 1`, e no dia seguinte precisava lembrar de voltar para `0`. Quando eu esquecia, o Mac ficava dias sem dormir.

Então fiz o Acordado: um clique na barra de menus, com prazo para desligar sozinho ("até amanhã 07:00") e corte se a bateria ficar baixa. A senha é pedida uma vez só, para instalar uma regra que libera exatamente esse comando, e mais nada.

![Painel do Acordado](preview/panel-light-lid-with-permission.png)

## Modos

- **Manter acordado**: mesmo efeito do `caffeinate`. Segura uma `IOPMAssertion` (`PreventUserIdleSystemSleep`, e opcionalmente a da tela), então não pede senha. Com a tampa fechada o Mac ainda dorme.
- **Tampa fechada**: liga/desliga `pmset -a disablesleep 1/0`, que mantém o Mac funcionando com a tampa fechada. Isso exige root; por isso, na primeira vez, o app pede a senha de administrador uma única vez para instalar uma regra mínima do sudoers (veja [Segurança](#segurança)). Depois disso, não pede mais senha. Você remove a regra quando quiser com **Remover permissão** no painel, ou à mão (abaixo).

Os dois modos aceitam prazo (de 5 min a 8 h, "até 07:00" ou sem limite).

## Desligamento automático

O Acordado desliga os modos sozinho quando:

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
./build.sh                    # compila, assina (ad hoc), instala em ~/Applications/Acordado.app e abre
NO_INSTALL=1 ./build.sh       # só compila, em build-staging/
SIGN_IDENTITY="Meu Cert" ./build.sh   # assina com uma identidade de assinatura em vez de ad hoc
```

A interface é em inglês por padrão e também em português do Brasil (`Resources/*.lproj/Localizable.strings`); segue o idioma do sistema.

## Baixar

Baixe o `Acordado-1.0.0.dmg` na [última versão](https://github.com/moisesfernandes2921/acordado/releases/latest), abra e arraste o Acordado para Aplicativos. Apple Silicon (arm64), macOS 14 ou mais novo. A primeira abertura precisa do passo abaixo.

## Instalando um app não assinado

O app não é notarizado. Se você baixou um build em vez de compilar, o macOS vai se recusar a abrir na primeira vez:

1. Tente abrir o Acordado uma vez (vai ser bloqueado).
2. Abra **Ajustes do Sistema → Privacidade e Segurança**, role até a seção Segurança e clique em **Abrir Mesmo Assim** ao lado do Acordado.
3. Confirme com a senha ou o Touch ID.

No macOS 15 ou mais novo, clique direito → Abrir não basta mais. Compilar no seu próprio Mac evita isso.

## Segurança

Você deve saber exatamente o que este app pede. A única coisa privilegiada que ele faz é instalar (e remover) um arquivo, `/etc/sudoers.d/acordado`, com este conteúdo (aqui para o usuário `alice`):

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
sudo rm /etc/sudoers.d/acordado
sudo pmset -a disablesleep 0   # garante que o Mac volte a poder dormir
```

O código está em `src/Tampa.swift` e `src/Logic.swift`, com testes em `tests/main.swift`.

## Usando com a tampa fechada

Um MacBook fechado rodando com `disablesleep` esquenta, porque tem menos ventilação e continua trabalhando. Use na tomada, sobre uma superfície dura e plana, e nunca guarde o Mac na mochila enquanto estiver ligado. Desligue o modo quando terminar (o app também desliga com bateria baixa ou quando o prazo acaba).

## Licença

[MIT](LICENSE)
