# Bot Trader Muse — MetaTrader 5 (Forex)

Robô trader (Expert Advisor) para MetaTrader 5, criado para o Guilherme.
Estratégia simples e conservadora, pensada para começar com testes em conta demo.

## O que o robô faz

- **Estratégia:** cruzamento de médias móveis EMA 9 (rápida) x EMA 21 (lenta)
- **Filtro:** RSI 14 — compra só se RSI > 50, venda só se RSI < 50
- **Timeframe padrão:** M15
- **Símbolo padrão:** o símbolo do gráfico (ex.: EURUSD)
- **Apenas 1 posição por vez** — não abre outra operação enquanto uma estiver aberta
- **Stop loss:** 1,5x ATR(14)
- **Take profit:** 2x ATR(14)
- **Risco:** 1% do saldo por operação (padrão), com cálculo automático de lote
- **Avaliação:** só no fechamento de cada vela, para não gerar sinais repetidos
- **Proteções:** não opera sem stop, não opera com spread muito alto, respeita horário configurado

> ⚠️ **Aviso importante:** não há garantia de lucro. Trade envolve risco de perda, inclusive de todo o capital. Teste em conta demo antes de qualquer dinheiro real e nunca opere com dinheiro que você não pode perder.

## Arquivos

| Arquivo | O que é |
|---|---|
| `BotTrader_Muse.mq5` | O robô (Expert Advisor) em MQL5 |
| `README.md` | Este guia |

## 1. Como instalar no MT5

1. Abra o MetaTrader 5.
2. Vá em **Arquivo > Abrir Pasta de Dados**.
3. Entre na pasta `MQL5 > Experts`.
4. Copie o arquivo `BotTrader_Muse.mq5` para dentro dessa pasta.
5. Volte ao MT5 e abra o **MetaEditor** (tecla `F4` ou menu Ferramentas > Editor de Linguagem MetaQuotes).
6. No MetaEditor, abra `BotTrader_Muse.mq5` e clique em **Compilar** (tecla `F7`).
7. Se a compilação for bem-sucedida, deve aparecer `0 errors, 0 warnings` na parte de baixo.
   Se aparecer erro, não use o robô — revise o arquivo ou peça ajuda.
8. Volte ao MT5, clique com o botão direito no painel **Navegador > Expert Advisors** e escolha **Atualizar**.

## 2. Como testar no Testador de Estratégia (faça isso primeiro)

Teste **sempre com conta demo** antes de pensar em dinheiro real.

1. No MT5, abra uma **conta demo** na sua corretora (se ainda não tiver uma).
2. Abra o Testador de Estratégia (`Ctrl+R` ou menu Exibir > Testador de Estratégia).
3. Configure:
   - **Expert:** `BotTrader_Muse`
   - **Símbolo:** `EURUSD`
   - **Período:** `M15`
   - **Modelo:** `Cada tick baseado em ticks reais` (o mais fiel)
   - **Intervalo:** escolha um período passado, por exemplo, os últimos 3 a 6 meses
   - **Depósito inicial:** o valor que você pretende usar (ex.: 1.000)
4. Clique em **Iniciar** e aguarde o teste terminar.
5. Veja a aba **Resultados / Gráfico / Relatório**: lucro total, drawdown máximo, número de operações, taxa de acerto.
6. Repita o teste em outros períodos e outros pares (ex.: GBPUSD) antes de tirar conclusões. Um robô que lucra em um período pode perder em outro.

## 3. Como anexar ao gráfico (conta demo)

1. Abra o gráfico do **EURUSD, M15**, em uma conta **demo**.
2. No painel Navegador, arraste `BotTrader_Muse` para o gráfico (ou dê dois cliques nele).
3. Na janela de parâmetros, confira os valores (veja a tabela abaixo) e clique em **OK**.
4. Ative o **AutoTrading** (botão na barra superior do MT5 — ele deve ficar verde).
5. Verifique se aparece um rostinho / ícone sorrindo no canto do gráfico e se o log (aba Diário / Experts) mostra a mensagem `BotTrader_Muse iniciado`.
6. Acompanhe por dias ou semanas em demo antes de qualquer decisão sobre conta real.

## Parâmetros configuráveis

| Parâmetro | Padrão | O que faz |
|---|---|---|
| `InpMagic` | `20261204` | Número mágico — identifica as ordens deste robô |
| `InpRiskPercent` | `1.0` | Risco por operação, em % do saldo |
| `InpFixedLot` | `0.0` | Lote fixo. `0` = calcular o lote pelo risco |
| `InpMaxLot` | `1.0` | Lote máximo permitido |
| `InpTimeframe` | `M15` | Timeframe da estratégia |
| `InpSymbol` | *(vazio)* | Símbolo. Vazio = símbolo do gráfico |
| `InpFastEMA` | `9` | EMA rápida |
| `InpSlowEMA` | `21` | EMA lenta |
| `InpRSIPeriod` | `14` | Período do RSI |
| `InpRSIBuyLevel` | `50.0` | Compra só se RSI > este valor |
| `InpRSISellLevel` | `50.0` | Venda só se RSI < este valor |
| `InpATRPeriod` | `14` | Período do ATR |
| `InpSL_ATR` | `1.5` | Stop loss em múltiplos do ATR |
| `InpTP_ATR` | `2.0` | Take profit em múltiplos do ATR |
| `InpMaxSpreadPoints` | `30` | Spread máximo aceito (em pontos) |
| `InpStartHour` | `0` | Hora inicial de operação |
| `InpEndHour` | `23` | Hora final de operação |

Dicas:

- Para começar, **não mude nada** — use os padrões e teste em demo.
- Para ser mais conservador, diminua `InpRiskPercent` para `0.5`.
- Nunca aumente o risco para tentar recuperar perdas.

## Checklist antes de usar (mesmo em demo)

- [ ] Conta demo criada e ativa
- [ ] Arquivo compilado sem erros no MetaEditor
- [ ] Testado no Testador de Estratégia por pelo menos 3 meses de histórico
- [ ] Drawdown máximo do teste é um valor que você aceitaria perder
- [ ] AutoTrading ativado e robô anexado ao gráfico certo (EURUSD, M15)
- [ ] Você entende que o robô pode perder — e que nenhum robô garante lucro

## Limitações

- O robô opera apenas no MetaTrader 5. Ele **não** funciona no MetaTrader 4 (a linguagem é diferente, MQL4).
- O robô não se conecta a nenhuma corretora por conta própria: ele roda dentro do seu MT5, na sua conta.
- Ele não prevê notícias, eventos econômicos ou movimentos bruscos do mercado.
- O desempenho passado no Testador não garante desempenho futuro.

## Segurança

- Não compartilhe sua senha da corretora nem chaves de API com ninguém.
- Este robô não pede senha, chave de API ou dinheiro.
- Se alguém prometer lucro garantido com um robô, desconfie.

---

*Criado por Muse para Guilherme — dezembro de 2026. Use com responsabilidade e sempre em demo primeiro.*
