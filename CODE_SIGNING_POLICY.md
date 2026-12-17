# Política de assinatura de código / Code signing policy

> Free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org)

## Português

**Situação:** o pedido de assinatura gratuita para projetos de código aberto foi enviado à SignPath Foundation. Até a aprovação, as versões publicadas **não são assinadas**, e as notas de cada versão dizem isso.

### O que é assinado

Só o `Otimizador.exe` publicado na página de [Releases](https://github.com/giuseppetrevizan/otimizador-windows/releases) deste repositório. Ele é gerado pelo GitHub Actions ([`release.yml`](.github/workflows/release.yml)) a partir do código deste repositório, sem nenhuma etapa manual e sem código fechado: o `Otimizador.ps1` é convertido em `.exe` pelo [PS2EXE](https://github.com/MScholtes/PS2EXE), que também é de código aberto.

Nada além disso é assinado com esse certificado: nem programas de terceiros, nem versões modificadas feitas por outras pessoas.

### Funções da equipe

| Função | Quem |
|--------|------|
| Autor e revisor do código (committer e reviewer) | [Giuseppe Trevizan](https://github.com/giuseppetrevizan) |
| Aprovador de cada assinatura (approver) | [Giuseppe Trevizan](https://github.com/giuseppetrevizan) |

Contribuições de outras pessoas entram só por pull request revisado pelo mantenedor. A conta do GitHub e a conta da SignPath usam verificação em duas etapas.

### Privacidade

Este programa não envia nenhuma informação para outros computadores ou serviços, a menos que o usuário ou quem instala e opera o programa peça isso. Os únicos acessos à rede acontecem quando o usuário escolhe:

- **Procurar atualizações:** consulta o Windows Update da Microsoft, pelo próprio Windows.
- **Seguir pela rede / Carregar seleção:** lê um arquivo de seleção numa pasta compartilhada indicada pelo usuário e grava ali o registro (`logs\<computador>.log`).

O programa não tem telemetria, não coleta dados pessoais e não se conecta a servidores do projeto.

## English

**Status:** an application for free open source code signing has been submitted to the SignPath Foundation. Until it is approved, published releases are **not signed**, and each release's notes say so.

**What is signed:** only `Otimizador.exe`, published on this repository's [Releases](https://github.com/giuseppetrevizan/otimizador-windows/releases) page. It is built by GitHub Actions ([`release.yml`](.github/workflows/release.yml)) directly from the source code in this repository, with no manual steps and no proprietary code: `Otimizador.ps1` is wrapped into an executable by [PS2EXE](https://github.com/MScholtes/PS2EXE), which is also open source. No third-party software and no modified builds made by others are signed with this certificate.

**Team roles:** committer, reviewer and approver: [Giuseppe Trevizan](https://github.com/giuseppetrevizan). Outside contributions are only accepted through pull requests reviewed by the maintainer. Multi-factor authentication is enabled for GitHub and SignPath.

**Privacy:** this program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it. The only network access happens when the user chooses to search for updates (Windows Update, through Windows itself) or to follow a selection from a network share they specify (the log is written back to that share). There is no telemetry and no connection to project servers.
