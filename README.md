# otimizador-windows

Ferramentas gratuitas e de código aberto para deixar o **Windows 10/11** mais leve, limpo e sem avisos desnecessários.

## Download

Baixe a versão mais recente na página de **[Releases](https://github.com/giuseppetrevizan/otimizador-windows/releases/latest)**:

| Arquivo | Para quem |
|---------|-----------|
| **`Otimizador.exe`** | Mais simples: um arquivo só. Dê dois cliques e clique em **Sim** no UAC |
| **`otimizador-windows-vX.Y.Z.zip`** | Todos os utilitários em script (`.cmd` + `.ps1`), para quem prefere ver o código que vai rodar |

> **Aviso do SmartScreen:** o `.exe` não tem assinatura digital (certificados custam caro para um projeto gratuito). Na primeira vez o Windows pode mostrar "O Windows protegeu o computador". Clique em **Mais informações → Executar assim mesmo**. Se preferir, use a versão em script do `.zip`: o código é o mesmo que está neste repositório. Os hashes SHA256 de cada arquivo estão nas notas da release.

## Utilitários

| Utilitário | Para que serve |
|------------|----------------|
| [`Otimizador.exe` / `.cmd`](#otimizador-do-windows) | **Principal.** Diagnóstico do PC (hardware, disco, segurança, atualizações) e janela para escolher o que remover, desativar ou limpar: apps, programas, inicialização, serviços, privacidade, IA, desempenho e disco |
| [`SilenciarDefender.cmd`](#silenciar-notificações-da-segurança-do-windows) | Para os avisos da Segurança do Windows / Defender |
| [`LimparIA.cmd`](#desativar-ia-do-windows-e-liberar-espaço) | Versão simples, em texto, só para IA e limpeza de disco. O Otimizador já faz tudo isso |

---

# Otimizador do Windows

Programa com janela para **Windows 10/11**. Ele faz um diagnóstico completo do computador (hardware, disco, segurança e atualizações) e mostra, organizado em abas, tudo o que vem instalado ou ligado sem necessidade. Você marca o que quer remover, desativar ou limpar e clica em **Aplicar**.

> **Nada é alterado só por abrir o programa.** Ele apenas analisa. As alterações só acontecem quando você clica em **Aplicar selecionados** (ou num botão da Visão geral) e confirma.

## Como usar

1. Use o **`Otimizador.exe`** ou, na versão em script, deixe **`Otimizador.cmd`** e **`Otimizador.ps1`** na **mesma pasta**.
2. Dê **dois cliques** em **`Otimizador.exe`** (ou **`Otimizador.cmd`**) e clique em **Sim** no UAC.
3. Espere a análise terminar (de 30 segundos a alguns minutos). Uma barra de progresso mostra a etapa atual.
4. Leia a **Visão geral**: o resumo no topo mostra o que é urgente.
5. Escolha um **perfil** no rodapé ou marque os itens à mão em cada aba. Clicar em qualquer parte da linha (ou apertar **Espaço**) marca ou desmarca. Use o campo **Buscar**, acima das abas, para achar um item pelo nome ou pela descrição em todas as abas (acentos não importam; **Esc** limpa).
6. Clique em **Aplicar selecionados**, confira o resumo e confirme.
7. Acompanhe o progresso (veja abaixo) e a aba **Registro**, que mostra cada passo. No final, o programa oferece reiniciar o computador.

## Progresso e cancelamento

Enquanto os itens são aplicados, a janela continua respondendo e mostra:

- **Progresso geral:** "Aplicando 57 de 96: Xbox", com barra e tempo total decorrido.
- **Item atual:** tempo decorrido e, quando o Windows informa a porcentagem (**DISM** e **otimização do disco**), a porcentagem e uma **estimativa do tempo restante**.
- **Compactar o Windows** e a remoção de apps não informam porcentagem: a barra fica animada e o cronômetro corre, com o tempo típico ao lado (ex.: "normalmente de 10 a 30 minutos").
- **Cancelar:** o item atual termina (não dá para interromper o Windows no meio de uma compactação, por exemplo) e os itens seguintes são pulados. Eles continuam marcados para uma próxima vez.

## Abas

| Aba | O que mostra | O que faz |
|-----|--------------|-----------|
| **Visão geral** | Windows e prazo de suporte, compatibilidade com Windows 11, processador, memória, tempo de inicialização, discos (HD ou SSD, saúde, SMART, temperatura, desgaste), espaço livre, antivírus, firewall, Windows Update, PATH | Mostra um resumo com o que é **urgente** e o que merece **atenção**. Tem botões de manutenção (veja abaixo) |
| **Apps pré-instalados** | Apps da Microsoft Store (Notícias, Clima, Xbox, Solitaire, Clipchamp, Copilot, Candy Crush...). Apps fora da lista de conhecidos aparecem com o nome do menu Iniciar | Remove o app e impede que volte em contas novas |
| **Programas instalados** | Programas tradicionais (o mesmo que "Adicionar ou remover programas") | Abre o desinstalador de cada programa, um por vez. Programas "fantasma" (o desinstalador não existe mais) aparecem com **Remover da lista**, que apaga só a entrada que sobrou no registro |
| **Inicialização** | Programas que abrem sozinhos ao ligar o PC | Desativa ou reativa, igual ao Gerenciador de Tarefas. O programa continua instalado. Entradas que apontam para um programa que não existe mais aparecem com **Remover entrada** |
| **Serviços** | Serviços desnecessários (telemetria, Xbox, Fax, Mapas...) | Desativa ou volta ao padrão do Windows |
| **Tarefas agendadas** | Tarefas de telemetria e atualizadores de outros programas | Desativa ou reativa |
| **Privacidade e ajustes** | Telemetria, ID de anúncio, propagandas, apps instalados sozinhos, Widgets, Bing no Iniciar, Game DVR, IA, **plano de energia Alto desempenho**, **efeitos visuais leves**, transparência, **limpeza automática mensal**, **atalhos de acessibilidade** (o aviso das Teclas de Aderência ao apertar Shift 5 vezes), **apps de fabricantes instalados sozinhos**, **extensões dos arquivos** e, no Windows 11, **"Finalizar tarefa"** na barra e **menu de contexto clássico** | Aplica ou reverte cada ajuste |
| **Limpeza de disco** | Temporários, Windows Update, relatórios de erro, **sobras de atualizações grandes** (`$WinREAgent`, `$SysReset`, `$Windows.~WS`, `$GetCurrent`), **cache dos navegadores**, lixeira, Windows.old, hibernação, Recall, **compactar o Windows**, **desfragmentar/TRIM** | Apaga ou otimiza e mostra quanto espaço foi liberado |
| **Arquivos grandes** | Os 50 maiores arquivos (acima de 100 MB) nas pastas dos usuários | Move para a Lixeira ou, com a opção **Excluir definitivamente** marcada, apaga de vez. Dois cliques na linha abrem a pasta do arquivo |
| **Registro** | Tudo o que foi feito, item por item | Também é salvo em `otimizador-AAAAMMDD-HHMMSS.log` na pasta do programa |

### Botões da Visão geral

| Botão | O que faz |
|-------|-----------|
| **Copiar relatório** | Copia o diagnóstico inteiro em texto, para colar numa mensagem |
| **Reparar Windows (DISM + SFC)** | Verifica e conserta arquivos corrompidos do Windows. Leva de 15 a 60 minutos e precisa de internet. Uma janela preta mostra o progresso |
| **Corrigir PATH do sistema** | Recoloca as pastas do Windows que faltam no PATH (causa do erro "powershell não é reconhecido"). Salva o valor anterior num arquivo `backup-path-*.txt` |
| **Procurar atualizações pendentes** | Consulta o Windows Update e lista o que falta instalar |
| **Abrir Segurança do Windows** | Atalho para ligar/configurar o antivírus |

## Perfis

Escolha no rodapé. O perfil só **marca** os itens, e nada é aplicado até você clicar em Aplicar.

| Perfil | Marca |
|--------|-------|
| **Recomendado (padrão)** | Todos os itens "Recomendado" |
| **Básico (só o mais seguro)** | Só ajustes de privacidade, tarefas de telemetria, inicialização e limpeza básica. Não remove apps nem mexe em serviços |
| **PC de caixa / loja** | Recomendado + plano de energia Alto desempenho, efeitos visuais leves, sem transparência, limpeza mensal automática, cache dos navegadores e limpeza do DISM |
| **Completo (máximo)** | Tudo o que é "Recomendado" e "Opcional" conhecido, exceto lixeira, programas desconhecidos na inicialização e apps desconhecidos |

Em **nenhum** perfil são marcados: itens "Cuidado" (impressora, Bluetooth, drivers...), arquivos grandes, programas desconhecidos na inicialização (podem ser o sistema da loja) e ações que desfazem otimizações.

## Vários computadores

Monte a seleção uma vez, no primeiro PC: deixe marcado exatamente o que quer e clique em **Salvar seleção** (gera um `.json`, por exemplo `loja.json`). **PC já otimizado?** Ao salvar, o Otimizador oferece usar este PC como **modelo**: entram no arquivo também os itens que já aparecem como "Já otimizado" e os apps recomendados que não estão mais instalados (provavelmente removidos). Assim os outros PCs ficam iguais a este, mesmo que aqui não reste nada marcado.

Depois escolha um dos três jeitos abaixo. Em todos, itens que não existem no outro PC ou que já estão otimizados são ignorados.

| Jeito | Como funciona | Bom para |
|-------|---------------|----------|
| **Carregar seleção** | No outro PC, abra o Otimizador, clique em **Carregar seleção** e depois em **Aplicar** | Conferir tudo na tela antes |
| **Atalho de dois cliques** | Ao salvar a seleção, aceite criar o atalho: a pasta ganha o `Otimizador.exe` e o `Aplicar loja.cmd`. Leve a pasta num pendrive ou deixe numa pasta compartilhada e dê dois cliques no `.cmd` em cada PC | Poucos PCs, sem configurar nada |
| **Seguir pela rede** (recomendado para lojas) | Cada PC passa a aplicar sozinho o `loja.json` de uma pasta compartilhada. Para mudar todos os PCs, basta trocar o arquivo | Vários caixas na mesma rede |

O atalho e o "Seguir pela rede" aplicam sem janela: **Programas** (os desinstaladores pedem cliques) e **Arquivos grandes** ficam de fora, e o computador **nunca é reiniciado** sozinho.

### Seguir pela rede, passo a passo (funciona no Windows 10/11 Home)

**1. Crie a pasta compartilhada** num PC que fique ligado quando os caixas forem ligados (escritório ou um dos caixas):

1. Crie a pasta, por exemplo `C:\Otimizador`, e salve nela o `loja.json` (botão **Salvar seleção**).
2. Clique com o botão direito na pasta → **Propriedades** → **Compartilhamento** → **Compartilhar...**
3. Adicione o usuário dos caixas com permissão de **Leitura** e clique em **Compartilhar**. Anote o caminho mostrado, por exemplo `\\ESCRITORIO\Otimizador`.

> **Segurança:** quem puder **alterar** o `loja.json` decide o que todos os caixas aplicam. Deixe os caixas só com **Leitura** e não use "Todos" com permissão de alteração. O programa em si nunca roda da rede: cada caixa usa a própria cópia em `C:\ProgramData\Otimizador`.

**2. Garanta que o caixa consegue abrir a pasta:** no caixa, abra o Explorador de Arquivos e digite `\\ESCRITORIO\Otimizador` na barra de endereço. Se pedir usuário e senha, digite os de uma conta do PC da pasta e marque **Lembrar minhas credenciais**. Se o caixa tiver uma conta com o **mesmo nome e a mesma senha** no PC da pasta, nem pede.

**3. Em cada caixa**, abra o Otimizador **com a conta do caixa** (ex.: CAIXA), clique em **Seguir pela rede...** e escolha o `loja.json` pelo caminho de rede (`\\ESCRITORIO\Otimizador\loja.json`). Pronto.

A partir daí, o caixa:

- aplica a seleção **5 minutos depois de entrar no Windows** e **todo dia às 6h** (ou assim que ligar, se estava desligado);
- pula o que já está otimizado, então as próximas execuções levam segundos;
- faz as limpezas no máximo a cada **7 dias** (DISM, compactação e otimização do disco a cada **30 dias**);
- grava o resultado em `C:\ProgramData\Otimizador\selecao-rede.log` e, se a pasta permitir gravação, em `logs\NOME-DO-PC.log` na pasta da rede: dá para conferir todos os caixas num lugar só.

Para ver o estado, aplicar na hora ou parar de seguir, clique de novo em **Seguir pela rede...** no caixa.

### Linha de comando

| Comando | O que faz |
|---------|-----------|
| `Otimizador.exe -Selecao loja.json` | Abre a janela já com os itens do arquivo marcados |
| `Otimizador.exe -Selecao loja.json -Silencioso` | Aplica sem janela (código de saída 0 = ok, 1 = arquivo inacessível, 2 = algum item falhou) |
| `Otimizador.exe -Selecao loja.json -Silencioso -Resumo` | Igual, mas mostra o resultado no final (é o que o atalho `.cmd` usa) |

## Cores e níveis

| Nível | Significado |
|-------|-------------|
| **Recomendado** (verde) | Seguro para a maioria das pessoas. Já vem marcado |
| **Opcional** (cinza) | Depende do seu uso (ex.: Teams, Spotify, OneDrive). Vem desmarcado |
| **Cuidado** (vermelho, linha rosada) | Pode fazer falta: drivers, bibliotecas, impressora, Bluetooth, Fotos, Calculadora... Nunca vem marcado, e "Marcar todos" também não marca esses |
| **Já otimizado** (verde, linha cinza no fim da lista) | Já foi feito numa execução anterior. Nunca vem marcado. Marcar esse item **desfaz** a otimização, por isso o programa pede confirmação |
| **Já limpo** / **Já vazia** | A pasta tem menos de 20 MB (ou a Lixeira está vazia): não vale a pena limpar agora |

Embaixo de cada aba aparece um resumo, por exemplo "2 recomendado(s) pendente(s) | 9 já otimizado(s)". Se tudo já foi feito, **Marcar recomendados** avisa que não há nada pendente.

Apps essenciais, como Microsoft Store, Segurança do Windows, codecs de vídeo e imagem e bibliotecas do sistema, **não aparecem na lista** para não serem removidos por engano.

## Segurança e como desfazer

- **Ponto de restauração:** a opção "Criar ponto de restauração antes" vem marcada. Se os serviços necessários estiverem desativados ou a Proteção do Sistema estiver desligada, o programa pergunta se pode religá-los (limitando a 5% do disco).
- **Backup do registro:** antes de aplicar, as chaves que serão alteradas (ajustes, serviços, inicialização e entradas de programas fantasma) são exportadas para uma pasta `backup-registro-AAAAMMDD-HHMMSS`. Para voltar, dê dois cliques no `.reg`.
- **Reversível pelo próprio programa:** Inicialização, Serviços, Tarefas e Ajustes. Clique em **Analisar novamente**: os itens já otimizados aparecem como **Já otimizado**, com a ação **Desfazer (reativar)** ou **Desfazer (reverter)**.
- **Arquivos grandes:** por padrão vão para a Lixeira e podem ser recuperados até ela ser esvaziada. Com **Excluir definitivamente** marcado (pede confirmação), são apagados de vez e **não** podem ser recuperados.
- **Entradas quebradas:** o Otimizador **não** é um "limpador de registro" genérico (a própria Microsoft não recomenda esse tipo de ferramenta). Ele só remove entradas que comprovadamente apontam para algo que não existe mais: inicialização com o programa apagado e programas fantasma na lista de desinstalação. O caminho é conferido também nas pastas de 32 bits antes de considerar quebrado, e as chaves vão para o backup acima.
- **Não reversível:** apps removidos (reinstale pela Microsoft Store), programas desinstalados (reinstale pelo instalador) e a limpeza de disco.

## Limpeza automática mensal

Ativada em **Privacidade e ajustes → Limpeza automática mensal**. Cria a tarefa `\Otimizador\Limpeza mensal` no Agendador de Tarefas, que roda a cada 4 semanas (segunda-feira, 12h, ou assim que o PC ligar se estiver desligado nesse horário). Ela apaga temporários com mais de 7 dias, downloads do Windows Update, cache de entrega e relatórios de erro. O script é copiado para `C:\ProgramData\Otimizador` e o registro fica em `C:\ProgramData\Otimizador\limpeza-automatica.log`. Ao terminar, aparece uma **notificação do Windows** para quem estiver usando o computador, com o espaço liberado. Para desligar, use a ação **Reverter** no mesmo item.

No modo **Seguir pela rede**, o caixa também mostra uma notificação quando algum item da seleção é aplicado (nada aparece quando está tudo em dia).

## Problemas comuns

**A janela não abre / pisca e fecha**
Confira se o `Otimizador.ps1` está na mesma pasta do `Otimizador.cmd`. Se aparecer uma janela preta com erro, tire uma foto e envie.

**A janela parece travada**
Algumas etapas demoram: a análise inicial (principalmente "Arquivos grandes"), o ponto de restauração, a remoção de apps, o reparo do Windows, a compactação e o DISM. Acompanhe pela barra de baixo e pela aba Registro.

**Um item deu `[FALHOU]`**
Alguns itens são protegidos pelo próprio Windows e não aceitam alteração. Os outros itens continuam sendo aplicados normalmente. O motivo aparece na aba Registro.

**Desativei algo e senti falta**
Abra o Otimizador de novo. O item aparece como **Já otimizado**, no fim da lista da aba: marque, confirme que quer desfazer e aplique.

**Apps falham com o erro `0x80070002`**
Isso costuma acontecer em computadores que já tiveram uma conta de usuário apagada. Os apps continuam "registrados" nessa conta que não existe mais, e o Windows cancela a remoção geral. O Otimizador contorna sozinho: se a remoção geral falhar, ele remove o app conta por conta, só nas contas que existem. Também deixa de mostrar apps que só restam na conta apagada.

**"O serviço não pode ser iniciado porque está desabilitado" no ponto de restauração**
O serviço *Cópia de Sombra de Volume* (VSS), que o Windows usa para criar pontos de restauração, está desativado. O Otimizador pergunta se pode reativá-lo em modo Manual, que é o padrão do Windows. Se a Proteção do Sistema estiver desligada no disco, ele também pergunta se pode ligá-la, limitada a 5% do disco.

---

# Silenciar notificações da Segurança do Windows

Utilitário para **Windows 10/11** que desliga os avisos da Segurança do Windows (Defender) e do "Segurança e Manutenção". Isso inclui o aviso **"A proteção contra vírus está desativada"**, que continua aparecendo mesmo depois de desligar o Defender.

> O utilitário altera **só as notificações**. Ele não liga, não desliga e não remove o antivírus, e tudo pode ser desfeito pelo próprio menu.

---

## Por que os avisos continuam aparecendo?

Quem mostra esses avisos não é o antivírus. É a **Central de Segurança do Windows**, que fica vigiando o estado da proteção. Quando ela percebe que o Defender está desligado, avisa sem parar. Por isso desligar o Defender não resolve: é preciso desligar as notificações da Central.

---

## Como usar

1. Baixe o **`.zip`** da página de [Releases](https://github.com/giuseppetrevizan/otimizador-windows/releases/latest) e extraia em qualquer pasta.
2. Dê **dois cliques** em **`SilenciarDefender.cmd`**.
3. Na janela do Controle de Conta de Usuário (UAC), clique em **Sim**. O utilitário precisa de permissão de administrador e pede sozinho.
4. No menu, digite **`1`** e aperte **Enter**.
5. Confira se todas as linhas aparecem como **`[OK]`**.
6. **Reinicie o computador.**

### Opções do menu

| Opção | O que faz |
|-------|-----------|
| **1** – Silenciar todas as notificações | Grava as configurações que desligam os avisos e escondem o ícone da bandeja |
| **2** – Restaurar notificações | Apaga todas as configurações gravadas pela opção 1, e o Windows volta ao padrão |
| **3** – Ver status atual | Mostra o valor de cada configuração (`não definido` significa padrão do Windows) |
| **0** – Sair | Fecha o utilitário |

> O Windows pode mostrar o aviso **"O Windows protegeu o computador"** (SmartScreen), porque o arquivo foi baixado da internet. Clique em **Mais informações → Executar assim mesmo**. Se preferir, antes de abrir: botão direito no arquivo → **Propriedades** → marque **Desbloquear** → **OK**.

---

## O que é alterado

Todas as alterações são valores no registro do Windows.

**Política de grupo** (a mesma de `gpedit.msc` → *Componentes do Windows → Segurança do Windows → Notificações*)

- `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Notifications`
  - `DisableNotifications = 1`: desliga todas as notificações
  - `DisableEnhancedNotifications = 1`: desliga também as notificações "não críticas"
- `HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\Systray`
  - `HideSystray = 1`: esconde o ícone com o "X" perto do relógio

**Preferências da Segurança do Windows**

- `HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications`
  - `DisableNotifications` e `DisableEnhancedNotifications`
- `...\Virus and threat protection`
  - `SummaryNotificationDisabled`, `NoActionNotificationDisabled` e `FilesBlockedNotificationDisabled`
- `...\Account protection`
  - `DisableNotifications`, `DisableWindowsHelloNotifications` e `DisableDynamiclockNotifications`

**Central de notificações do usuário**

- `HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\<app>` → `Enabled = 0` para:
  - `Windows.SystemToast.SecurityAndMaintenance` (Segurança e Manutenção)
  - `Windows.Defender.SecurityCenter`
  - `Microsoft.Windows.SecHealthUI_cw5n1h2txyewy!SecHealthUI` (aplicativo Segurança do Windows)

---

## Problemas comuns

**Alguma linha aparece como `[FALHOU]`**
O utilitário não está rodando como administrador. Feche e abra de novo, e clique em **Sim** no UAC. Se continuar falhando, pode ser bloqueio de alguma política da empresa ou da escola (em computadores gerenciados, o administrador da rede controla essas configurações).

**Os avisos continuaram depois de silenciar**
Reinicie o computador. Algumas configurações só valem depois de reiniciar ou de sair e entrar de novo na conta.

**Uso uma conta comum e digito a senha de outra conta de administrador**
A parte da *central de notificações* (`HKCU`) é gravada na conta que aprovou o UAC, e não na sua. As outras configurações valem para o computador todo, então na maioria dos casos isso já basta.

**Quero manter o ícone da bandeja**
Abra o `SilenciarDefender.cmd` no Bloco de Notas e apague a linha que contém `HideSystray`.

**Quero voltar tudo como era**
Rode o utilitário de novo, escolha a opção **2** e reinicie o computador.

---

## Aviso

Sem notificações, o Windows **não vai avisar** se o computador ficar sem proteção ou se algo for bloqueado. Se você não usa outro antivírus, confira de vez em quando o estado da proteção no aplicativo **Segurança do Windows**.

---

# Desativar IA do Windows e liberar espaço

Utilitário para **Windows 11** que desliga os recursos de IA (Copilot, Recall, Click to Do e a IA do Paint e do Bloco de Notas), remove os apps e dados de IA e faz uma limpeza geral do disco.

> **Antes de começar, saiba quanto a IA ocupa:**
> - **Computador comum** (a grande maioria): a IA ocupa pouco, geralmente de algumas dezenas a poucas centenas de MB, quase tudo do app Copilot. O espaço que faz diferença costuma vir da **limpeza geral** (opção 4).
> - **Copilot+ PC** (notebooks novos com NPU, vendidos como "Copilot+"): esses guardam modelos de IA locais e capturas do Recall, que podem ocupar vários GB.
>
> Rode o **Diagnóstico** (opção 1) para ver os números do seu computador antes de apagar qualquer coisa.

## Como usar

1. Deixe **`LimparIA.cmd`** e **`LimparIA.ps1`** na **mesma pasta**.
2. Dê **dois cliques** em **`LimparIA.cmd`** e clique em **Sim** no UAC.
3. Escolha **`1`** (Diagnóstico) e veja o que ocupa espaço.
4. Use as outras opções conforme o que apareceu. Toda remoção pergunta **S/N** antes de apagar.
5. **Reinicie o computador** no final.

> O `.cmd` abre o PowerShell com permissão de executar o script **só nesta vez**. Não é preciso mudar a política de execução do Windows.

## Opções do menu

| Opção | O que faz | Altera algo? |
|-------|-----------|--------------|
| **1** – Diagnóstico | Mostra o espaço livre, os apps e modelos de IA instalados (com tamanho), o estado do Recall e o que mais ocupa espaço | Não |
| **2** – Desativar recursos de IA | Grava bloqueios no registro: Copilot, botão do Copilot na barra de tarefas, Recall, Click to Do, IA do Paint e do Bloco de Notas. Isso impede que voltem com as atualizações | Sim (reversível pela opção 5) |
| **3** – Remover apps e dados de IA | Desinstala os apps e modelos de IA encontrados, remove o recurso Recall e apaga as capturas do Recall. Pergunta item por item | Sim |
| **4** – Limpeza geral do disco | Apaga temporários, downloads do Windows Update, cache de entrega e relatórios de erro. Depois pergunta sobre os itens opcionais | Sim |
| **5** – Restaurar recursos de IA | Remove os bloqueios da opção 2 | Sim |

### O que a opção 3 pode remover

| Item | Pacote |
|------|--------|
| Copilot (app) | `Microsoft.Copilot` |
| Copilot (integração do Windows) | `Microsoft.Windows.Ai.Copilot.Provider` |
| Microsoft 365 Copilot | `Microsoft.MicrosoftOfficeHub`: é só o atalho/portal do Office. Word, Excel etc. **não** são afetados |
| Experiências de IA (Recall / Click to Do) | `MicrosoftWindows.Client.AIX` |
| Modelos de IA locais (Copilot+ PC) | `WindowsWorkload.*` |
| Recurso Recall | recurso opcional do Windows |
| Capturas do Recall | pasta `%LOCALAPPDATA%\CoreAIPlatform.00` |

Pacotes que o Windows marca como **protegidos** não são removidos. Eles aparecem como `[--] protegido pelo Windows`.

### Itens opcionais da opção 4 (sempre perguntam antes)

| Item | Observação |
|------|------------|
| Componentes antigos de atualizações (DISM) | Seguro, mas demorado (5 a 30 min) |
| Lixeira | Apaga de vez o que está nela |
| Windows anterior (`Windows.old`) | Costuma ocupar de 10 a 30 GB. Sem ele **não dá para voltar** à versão anterior do Windows |
| Hibernação (`hiberfil.sys`) | Libera mais ou menos o tamanho da memória RAM. Também desliga a Inicialização Rápida. Para religar: `powercfg /h on` |

No final de cada opção aparece o resumo: **espaço livre antes, agora e o total liberado**.

## Desfazer

- **Bloqueios de IA:** opção **5**, depois reinicie.
- **Apps removidos:** instale de novo pela **Microsoft Store** (ex.: "Copilot").
- **Recall:** em **Ativar ou desativar recursos do Windows**, marque **Recall** (só em Copilot+ PC).
- **Hibernação:** `powercfg /h on` em um prompt de administrador.
- **Lixeira, Windows.old, temporários:** não têm volta.

## Problemas comuns

**A janela abre e fecha na hora**
Confira se o `LimparIA.ps1` está na mesma pasta do `LimparIA.cmd`.

**Aparece `[FALHOU]` ao remover um app**
Alguns pacotes de sistema não aceitam remoção mesmo como administrador. Os bloqueios da opção 2 continuam valendo e deixam o recurso desligado.

**O Copilot voltou depois de uma atualização**
Rode a opção **2**. Ela impede o reaparecimento. A opção 3 sozinha só remove o que existe agora.

**O Copilot do Microsoft Edge continua aparecendo**
O Edge tem configuração própria: **Edge → Configurações → Copilot e barra lateral** → desligue as opções.

---

# Contribuir

Achou um bug, tem uma sugestão ou quer adicionar um app, serviço ou ajuste aos catálogos? Veja o [CONTRIBUTING.md](CONTRIBUTING.md). Issues e pull requests são bem-vindos.

Ao relatar um problema, anexe o texto do botão **Copiar relatório** (aba Visão geral) e o arquivo `otimizador-*.log`.

# Licença

[GPL-3.0](LICENSE). Você pode usar, estudar, modificar e redistribuir, desde que versões modificadas continuem abertas sob a mesma licença.

Este software é fornecido **sem nenhuma garantia**. Ele altera configurações do sistema: crie um ponto de restauração (o programa oferece isso antes de aplicar) e use por sua conta e risco.
