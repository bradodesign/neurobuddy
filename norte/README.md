# Norte (nome de trabalho) — v0.5.1

O dia em três modos: **Arranque → Foco → Fecho**, num widget no canto do ecrã (estilo UX Messy).
Declaras a tarefa e o tempo. O Norte lê **o contexto** (o título da janela da frente) para perceber
se o que estás a fazer tem a ver com isso, e só te chama quando te dispersas.
O Fecho de hoje deixa o primeiro passo de amanhã, e o Arranque de amanhã começa por aí.

Tudo local. Guarda: preferências, objetivos de hoje, primeiro passo de amanhã, minutos por objetivo/app
dos últimos 7 dias e contadores do mês. **Nunca guarda títulos de janelas**: são lidos, comparados e esquecidos.

## Instalar
- **Neste Mac / atualizar:** duplo clique em **Instalar Norte.command** (se o macOS bloquear: botão direito → Abrir).
  Compila e instala `~/Applications/Norte.app` com ícone; extensão do Chrome só se pedires.
- **Para dar a outras pessoas:** `sh scripts/make_dmg.sh` → `dist/Norte-0.5.1.dmg` ("arrastar para Aplicações").
  Sem conta Apple Developer a app não vai assinada: na 1.ª vez, botão direito → Abrir.
- Precisa das ferramentas da Apple (o instalador pede-as se faltarem).

## O que há de novo na v0.5
- **Contexto em vez de listas de apps.** O Norte compara o título da janela (separador do Chrome, ficheiro do Figma,
  conversa do Claude…) com a tarefa e os objetivos. "NeuroBuddy Northmark Benchmarking – Chrome" conta para
  "Benchmarking do Norte". Precisa da permissão de **Acessibilidade** (pedida na configuração; dá para recusar).
- **"Faz parte da tarefa"** no aviso: ensina o Norte; aquele tipo de título deixa de contar como dispersão.
- **Estás noutro objetivo?** Ao fim de 3 min noutro objetivo do dia: "Mudamos a sessão para aí?" (sem ralhar).
- **Esqueceste-te de começar?** 8 min a trabalhar num objetivo sem sessão: "Começamos a contar?".
- **Para onde foi o tempo**, no Fecho: minutos por objetivo e top de "outros". **Semana**: últimos 7 dias.
- **Ler não é estar preso:** num documento da tarefa, o aviso de "parado" só vem aos 8 min.
- Correções da jornada: sessão sobrevive a fechar a app; colunas Bluetooth (pergunta 1 vez se é fones);
  editar/apagar objetivos; dias de trabalho (sem Arranque ao fim de semana); widget lembra onde o deixaste
  e abre no ecrã onde está o rato; atalho **⌥⌘N** mostra/esconde; Preferências no estilo do Norte;
  o "Bom dia" já não fala a meio de uma sessão.
- **Ícone** do Norte (app, barra de menu, extensão, favicon em `assets/icon/`).
- A classificação de apps (trabalho/distrai/depende) passou a ser **opcional** (menu ◎ → Classificar apps…):
  com o contexto ligado, quase nunca é precisa.

## Testes
`node --test tests/*.test.mjs` — 42 testes, incluindo 10 jornadas simuladas (tests/journeys.test.mjs):
foco puro, IA no browser sobre a tarefa, separadores sem relação, YouTube, esquecer a tarefa, ler sem mexer,
trabalhar sem sessão, "faz parte da tarefa", avisos ignorados, para onde foi o tempo.
O motor em Swift (ContextEngine.swift, DriftEngine.swift) espelha o JS linha a linha.

## Os três modos
| Modo | Quando | O que acontece |
|---|---|---|
| **Arranque** | Primeira vez que estás ao computador no dia | Frase discreta no ícone ("Bom dia… Ontem ficou: X"). Abres e escreves 1 a 3 objetivos, ou saltas. |
| **Foco** | Quando começas uma sessão | Tarefa + tempo. Escolhes um objetivo de hoje ou escreves outra coisa. Avisos quando te dispersas, quando ficas parado e após 90 min sem pausa. |
| **Fecho** | Quando quiseres; a partir das 17h (configurável) há um aviso discreto | Marcas o que ficou feito, o que fica em aberto e o **primeiro passo de amanhã**. |

Nada salta em janela sozinho. Os avisos de Arranque e Fecho aparecem uma vez por dia, só no ícone (e em voz, se a ligares).

## App Mac (menu bar), macOS 13+
    cd ~/Documents/norte/mac-app
    swift run

Menu ◎: Começar o dia… (⌘D) · Nova sessão… (⌘N) · objetivos de hoje (clica para começar) · Fechar o dia… · Silenciar 15 min · Preferências…
As preferências da v0.2 continuam válidas.

## Extensão Chrome
1. chrome://extensions → "Modo de programador" → "Carregar sem compactação" → pasta `extension/`
2. Se já tinhas a v0.2: clica em recarregar na extensão.
3. O popup mostra o modo em que estás: Arranque, entre sessões (com os objetivos de hoje), Foco ou Fecho.

Nota: a extensão e a app Mac ainda não partilham dados. Cada uma tem o seu plano do dia.

## Relatório do mês (beta)
O Norte conta só números, neste dispositivo: sessões, avisos por tipo, silenciar, dias com Arranque e Fecho, objetivos feitos.
Nunca guarda nomes de apps, sites, tarefas ou horas. Guarda os últimos 3 meses.
No início de cada mês aparece um aviso discreto: "Relatório do mês pronto".
- **Extensão:** link "Relatório" no popup → página com pré-visualização, 3 perguntas (nota, o que ajudou, o que irritou) e
  "Enviar por email" / "Copiar" / "Descarregar .json". Nada sai sem a pessoa carregar em Enviar no próprio email.
- **App Mac:** menu "Relatório do mês…" → grava `norte-relatorio-AAAA-MM.md` e `.json` em Transferências.
Antes da beta: põe o email do Norte em `shared/core.json` → `report.feedbackEmail` e corre `sh scripts/sync.sh`.

## Vozes (VoiceStudio)
111 frases em `shared/voice-lines.json`, em 9 tipos (dispersão 20, parado 15, pausa 12, fim de sessão 12,
bom dia 12, objetivo feito 12, 3 de 3 8, sugerir fecho 10, dia fechado 10). Sem nome nem tarefa: a tarefa aparece no cartão.
As apps escolhem um clip ao acaso sem repetir até usarem todos ("saco baralhado"). Sem clips, usam a voz do sistema.

    # 1. No VoiceStudio: cria um perfil de voz (ex: "Norte"), de preferência a partir de uma referência em português de Portugal
    python3 scripts/gen_voices.py --list                                  # ver vozes
    python3 scripts/gen_voices.py --voice Norte --kinds drift --limit 3   # testar 3
    python3 scripts/gen_voices.py --voice Norte                           # gerar as 111
    sh scripts/sync.sh                                                    # copiar para a extensão e a app

Atenção: o motor por defeito do VoiceStudio (OmniVoice) tem licença **não comercial** (CC-BY-NC) e pede crédito aos autores.

## Estrutura
    shared/core.json        limiares, tempos e frases: FONTE ÚNICA para os dois lados
    scripts/sync.sh         copia o core.json para a extensão e para a app (corre depois de o editar)
    extension/
      drift.js  day.js  say.js     lógica pura (testada em Node)
      background.js                liga o Chrome à lógica
      popup.*  options.*  ui.css   interface
    mac-app/Sources/Norte/
      Core/    Core, DriftEngine, Day, Phrases, Prefs   (espelham drift.js e day.js)
      UI/      MenuBar, Dialogs, PrefsUI
      Output/  Notifier (ambiente → voz → notificação), Voice
      App/     AppDelegate (liga tudo)
    shared/voice-lines.json frases para gerar em áudio; shared/voice/ = áudios gerados
    scripts/gen_voices.py   gera os áudios com o VoiceStudio (http://localhost:3900)
    tests/                  node --test tests/*.test.mjs

Para mudar uma frase ou um limiar: edita `shared/core.json`, corre `sh scripts/sync.sh` e recarrega os dois.

## O que mudou da v0.2
- **Modos Arranque e Fecho**, com o Fecho a alimentar o Arranque seguinte. Se não fechares o dia, o Arranque sugere o que ficou por fazer.
- **Frases e limiares num só ficheiro** (`shared/core.json`), em vez de duplicados em JS e Swift.
- **App Mac separada por responsabilidades** (o `main.swift` tinha 210 linhas e fazia tudo).
- Bugs corrigidos:
  - "Silenciar" gastava avisos e aumentava o recuo em silêncio. Agora o silêncio não mexe em nada.
  - Extensão: navegar para outro site no mesmo separador não contava como troca.
  - Extensão: o sinal no ícone ficava preso depois de a sessão acabar.
  - Extensão: "preso" disparava mesmo a olhar para uma distração (a app Mac já não o fazia).
  - O botão "Silenciado" no popup nunca voltava ao normal.

## Limites conhecidos
- **O Swift não foi compilado por mim** (não tenho macOS aqui). A lógica está testada em Node (25 testes) e o Swift espelha-a linha a linha. Se o `swift run` der erro, cola o output.
- O código da v0.2 está em `_backup-v0.2/`.
- Os mesmos limites da v0.2: parado ≠ preso; a voz da extensão é manual; os limiares são palpites.
