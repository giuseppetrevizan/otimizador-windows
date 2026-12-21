# otimizador-windows

Programa gratuito e de código aberto para deixar o **Windows 10/11** mais leve e limpo.

## Download

Baixe a versão mais recente na página de **[Releases](https://github.com/giuseppetrevizan/otimizador-windows/releases/latest)**:

| Arquivo | Para quem |
|---------|-----------|
| **`Otimizador.exe`** | Mais simples: um arquivo só. Dê dois cliques e clique em **Sim** no UAC |
| **`otimizador-windows-vX.Y.Z.zip`** | O mesmo programa em script (`Otimizador.cmd` + `.ps1`), para quem prefere ver o código que vai rodar |

> **Aviso do SmartScreen:** por enquanto o `.exe` não tem assinatura digital. Na primeira vez o Windows pode mostrar "O Windows protegeu o computador". Clique em **Mais informações → Executar assim mesmo**. Se preferir, use a versão em script do `.zip`: o código é o mesmo que está neste repositório. Os hashes SHA256 de cada arquivo estão nas notas da release.

### Assinatura digital

As versões ainda **não são assinadas**. O projeto vai pedir de novo a assinatura gratuita para código aberto da SignPath Foundation quando tiver mais usuários. O GitHub Actions já está preparado para assinar o `Otimizador.exe` assim que houver um certificado. Veja a [política de assinatura](CODE_SIGNING_POLICY.md).

> Os scripts **SilenciarDefender** e **LimparIA** agora ficam no repositório [utilitarios-windows](https://github.com/giuseppetrevizan/utilitarios-windows).

---

# Otimizador do Windows

Programa com janela para **Windows 10/11**. Ele faz um diagnóstico completo do computador (hardware, disco, segurança e atualizações) e mostra, organizado em abas, tudo o que vem instalado ou ligado sem necessidade. Você marca o que quer remover, desativar ou limpar e clica em **Aplicar**.

> **Nada é alterado só por abrir o programa.** Ele apenas analisa. As alterações só acontecem quando você clica em **Aplicar selecionados** (ou num botão da Visão geral) e confirma.

## Como usar

1. Use o **`Otimizador.exe`** ou, na versão em script, deixe **`Otimizador.cmd`** e **`Otimizador.ps1`** na **mesma pasta**.
2. Dê **dois cliques** em **`Otimizador.exe`** (ou **`Otimizador.cmd`**) e clique em **Sim** no UAC.
3. Aparece a tela de abertura do Otimizador e, logo depois, a janela principal. Espere a análise terminar (de 30 segundos a alguns minutos). Uma barra de progresso mostra a etapa atual.
4. Leia a **Visão geral**: o resumo no topo mostra o que é urgente.
5. Escolha um **perfil** no rodapé ou marque os itens à mão em cada aba. Clicar em qualquer parte da linha (ou apertar **Espaço**) marca ou desmarca. Use o campo **Buscar**, acima das abas, para achar um item pelo nome ou pela descrição em todas as abas (acentos não importam; **Esc** limpa). A barra de baixo mostra quantos itens estão marcados e **quanto espaço eles vão liberar** (arquivos que vão para a Lixeira aparecem à parte, porque só liberam espaço quando ela é esvaziada).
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
| **Inicialização** | Programas que abrem sozinhos ao ligar o PC | Desativa ou reativa, igual ao Gerenciador de Tarefas. O programa continua instalado. Entradas que apontam para um programa que não existe mais aparecem com **Remover entrada**. Desativar o `MicrosoftEdgeAutoLaunch` também desliga a Inicialização rápida do Edge, que recriava a entrada. Programas de acesso remoto (AnyDesk, TeamViewer, RustDesk, RemoteMaster) aparecem como **Cuidado** |
| **Serviços** | Serviços desnecessários (telemetria, Xbox, Fax, Mapas...) | Desativa ou volta ao padrão do Windows |
| **Tarefas agendadas** | Tarefas de telemetria e atualizadores de outros programas | Desativa ou reativa |
| **Privacidade e ajustes** | Telemetria, ID de anúncio, propagandas, apps instalados sozinhos, Widgets, Bing no Iniciar, Game DVR, IA, **plano de energia Alto desempenho**, **efeitos visuais leves**, transparência, **limpeza automática mensal**, **atalhos de acessibilidade** (o aviso das Teclas de Aderência ao apertar Shift 5 vezes), **apps de fabricantes instalados sozinhos**, **extensões dos arquivos** e, no Windows 11, **"Finalizar tarefa"** na barra e **menu de contexto clássico** | Aplica ou reverte cada ajuste |
| **Limpeza de disco** | Temporários, Windows Update, relatórios de erro, **sobras de atualizações grandes** (`$WinREAgent`, `$SysReset`, `$Windows.~WS`, `$GetCurrent`), **cache dos navegadores** (se algum estiver aberto, pergunta se você fecha, se o Otimizador fecha ou se limpa assim mesmo), lixeira, Windows.old, hibernação, Recall, **compactar o Windows**, **desfragmentar/TRIM** | Apaga ou otimiza e mostra quanto espaço foi liberado. Depois de compactar, o item aparece como **Já compactado**, porque compactar de novo não libera nada |
| **Arquivos grandes** | Os 50 maiores arquivos (acima de 100 MB) nas pastas dos usuários | Move para a Lixeira ou, com a opção **Excluir definitivamente os marcados**, apaga de vez só os arquivos marcados (os outros continuam como "Mover p/ Lixeira"). Dois cliques na linha abrem a pasta do arquivo |
| **Registro** | Tudo o que foi feito, item por item | Também é salvo em `otimizador-AAAAMMDD-HHMMSS.log` na pasta do programa ou na pasta escolhida em **Pastas de backup e log...** |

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
- **Onde ficam os arquivos:** pelo link **Pastas de backup e log...**, no rodapé, você escolhe a pasta do backup do registro e a do log (o padrão é a pasta do programa). O ponto de restauração não entra nessa escolha: ele é guardado pelo próprio Windows numa pasta protegida do disco C: e não dá para mudar o lugar.
- **Reversível pelo próprio programa:** Inicialização, Serviços, Tarefas e Ajustes. Clique em **Analisar novamente**: os itens já otimizados aparecem como **Já otimizado**, com a ação **Desfazer (reativar)** ou **Desfazer (reverter)**.
- **Arquivos grandes:** por padrão vão para a Lixeira e podem ser recuperados até ela ser esvaziada. Com **Excluir definitivamente os marcados** ligado (pede confirmação), os arquivos marcados são apagados de vez e **não** podem ser recuperados.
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

**Widgets aparece como `[MANUAL]`**
A partir do Windows 11 24H2, uma proteção do próprio Windows (o driver UCPD) impede qualquer programa, mesmo rodando como administrador, de desligar os Widgets pelo registro. O Otimizador não tenta burlar essa proteção: no final, ele mostra como fazer à mão (**Configurações → Personalização → Barra de tarefas → Widgets**). Outra opção é remover o app **Widgets** na aba Apps pré-instalados. Depois disso, o item aparece como já aplicado.

**Desativei algo e senti falta**
Abra o Otimizador de novo. O item aparece como **Já otimizado**, no fim da lista da aba: marque, confirme que quer desfazer e aplique.

**Apps falham com o erro `0x80070002`**
Isso costuma acontecer em computadores que já tiveram uma conta de usuário apagada. Os apps continuam "registrados" nessa conta que não existe mais, e o Windows cancela a remoção geral. O Otimizador contorna sozinho: se a remoção geral falhar, ele remove o app conta por conta, só nas contas que existem. Também deixa de mostrar apps que só restam na conta apagada.

**"O serviço não pode ser iniciado porque está desabilitado" no ponto de restauração**
O serviço *Cópia de Sombra de Volume* (VSS), que o Windows usa para criar pontos de restauração, está desativado. O Otimizador pergunta se pode reativá-lo em modo Manual, que é o padrão do Windows. Se a Proteção do Sistema estiver desligada no disco, ele também pergunta se pode ligá-la, limitada a 5% do disco.

---

# Contribuir

Achou um bug, tem uma sugestão ou quer adicionar um app, serviço ou ajuste aos catálogos? Veja o [CONTRIBUTING.md](CONTRIBUTING.md). Issues e pull requests são bem-vindos.

Ao relatar um problema, anexe o texto do botão **Copiar relatório** (aba Visão geral) e o arquivo `otimizador-*.log`.

# Licença

[GPL-3.0](LICENSE). Você pode usar, estudar, modificar e redistribuir, desde que versões modificadas continuem abertas sob a mesma licença.

Este software é fornecido **sem nenhuma garantia**. Ele altera configurações do sistema: crie um ponto de restauração (o programa oferece isso antes de aplicar) e use por sua conta e risco.
