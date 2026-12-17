# Como contribuir

Obrigado por querer ajudar! Este guia explica como relatar problemas, sugerir itens e enviar código.

## Relatar um problema

Abra uma [issue](../../issues/new/choose) usando o modelo **Relatar problema** e anexe:

- O **relatório** da aba **Visão geral** (botão **Copiar relatório**, depois cole na issue)
- O arquivo de **log** (`otimizador-AAAAMMDD-HHMMSS.log`, na pasta do programa)
- A versão do Windows e o que você esperava que acontecesse

> Antes de colar, confira se o relatório não tem nada que você não queira tornar público (nome do computador, nomes de usuário nos caminhos de arquivos).

## Sugerir um app, serviço ou ajuste

Abra uma issue com o modelo **Sugestão** informando:

- O nome exato do pacote, serviço, tarefa ou chave do registro
- O que ele faz e por que vale remover ou desativar
- Se pode fazer falta para alguém (para decidir o nível: Recomendado, Opcional ou Cuidado)

## Enviar código (pull request)

1. Faça um **fork** do repositório e crie um branch: `git checkout -b feat/novo-item`
2. Faça a alteração e **teste num Windows de verdade** (10 ou 11). O ideal é testar num PC de testes ou numa máquina virtual
3. Abra o pull request descrevendo o que mudou e como testou

Ao abrir o pull request, uma verificação automática confere a sintaxe dos scripts.

### Onde fica cada coisa

| Arquivo | Conteúdo |
|---------|----------|
| `Otimizador.ps1` | Programa principal (interface + análise + execução) |
| `Otimizador.cmd` | Lançador: pede administrador e abre o `.ps1` |
| `SilenciarDefender.cmd` | Utilitário que silencia os avisos da Segurança do Windows |
| `LimparIA.ps1` / `.cmd` | Versão simples, em texto, para IA e limpeza |
| `.github/workflows/` | Verificação automática e geração do `.exe` nos Releases |

### Adicionar itens aos catálogos

No começo do `Otimizador.ps1` ficam os **catálogos**: listas com tudo o que o programa reconhece. Na maioria das contribuições basta acrescentar uma linha.

**App da Microsoft Store** (`$CatalogoApps`): padrão do nome do pacote, nome amigável, descrição e nível:

```powershell
@('Microsoft.BingNews', 'Notícias (Microsoft Start)', 'Feed de notícias da Microsoft.', 'Recomendado'),
```

Para descobrir o nome do pacote: `Get-AppxPackage | Select-Object Name`

**Serviço** (`$CatalogoServicos`): nome do serviço, título, descrição, nível e tipo de inicialização padrão do Windows (`Automatic` ou `Manual`), usado ao reativar:

```powershell
@('Fax', 'Fax', 'Envio de fax pelo computador.', 'Recomendado', 'Manual'),
```

**Tarefa agendada** (`$CatalogoTarefas`): pasta, nome, descrição e nível.

**Ajuste do registro** (`$CatalogoAjustes`): use as funções `Ajuste` e `Valor`. Cada `Valor` tem o caminho, o nome, o valor otimizado e o valor padrão do Windows. Com `$null` no padrão, o valor é apagado ao reverter:

```powershell
(Ajuste 'Widgets' 'Widgets (notícias e clima)' 'Desliga o painel de Widgets.' 'Recomendado' @(
    (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0 $null))),
```

### Regras do projeto

- **Tudo precisa ser reversível** pelo próprio programa ou documentado como irreversível (ex.: apps removidos).
- **Níveis**:
  - **Recomendado:** seguro para quase todo mundo e já vem marcado.
  - **Opcional:** depende do uso.
  - **Cuidado:** pode fazer falta (drivers, impressora, Bluetooth...) e nunca é marcado automaticamente.
- **Nada é feito sem confirmação**: abrir o programa só analisa.
- Nunca desativar o antivírus, o firewall ou o Windows Update. O programa pode **alertar** sobre eles, mas não desligá-los.
- **Textos da interface em português do Brasil.**

### Codificação dos arquivos

- `Otimizador.ps1` é salvo em **UTF-8 com BOM**. Sem o BOM, o Windows PowerShell 5.1 mostra os acentos errados. No VS Code: canto inferior direito → *Salvar com codificação* → **UTF-8 with BOM**.
- Arquivos `.ps1` e `.cmd` usam quebras de linha **CRLF**. O `.gitattributes` cuida disso sozinho.
- Os `.cmd` ficam em ASCII puro (sem acentos).

### Mensagens de commit

Seguimos [Conventional Commits](https://www.conventionalcommits.org/pt-br/), em português, com um escopo:

```
feat(otimizador): adiciona app Clipchamp ao catálogo
fix(otimizador): corrige remoção de apps com conta apagada
docs: explica a limpeza automática no README
```

## Licença

Ao contribuir, você concorda que sua contribuição será distribuída sob a licença [GPL-3.0](LICENSE) do projeto.
