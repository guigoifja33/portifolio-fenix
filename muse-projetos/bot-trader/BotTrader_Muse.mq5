//+------------------------------------------------------------------+
//|                                              BotTrader_Muse.mq5  |
//|  Robô trader para MetaTrader 5 (forex) - criado para o Guilherme  |
//|  Estratégia: cruzamento EMA 9 x EMA 21 + filtro RSI 14           |
//|  Gestão: 1 posição por vez, SL 1,5x ATR, TP 2x ATR, risco 1%      |
//|  IMPORTANTE: teste sempre em conta DEMO primeiro.                  |
//|  Não há garantia de lucro. Trade envolve risco de perda.           |
//+------------------------------------------------------------------+
#property copyright "Muse para Guilherme"
#property link      ""
#property version   "1.00"
#property description "EA conservador: EMA 9/21 + RSI 14, SL/TP por ATR, risco 1% por operação."
#property description "Use apenas em conta demo até validar a estratégia no Testador."

#include <Trade/Trade.mqh>

CTrade trade;

//--- Inputs: Geral
input group "=== Geral ==="
input ulong  InpMagic        = 20261204; // Número mágico (identifica as ordens do robô)
input double InpRiskPercent  = 1.0;      // Risco por operação (% do saldo)
input double InpFixedLot     = 0.0;      // Lote fixo (0 = calcular por risco)
input double InpMaxLot       = 1.0;      // Lote máximo permitido
input ENUM_TIMEFRAMES InpTimeframe = PERIOD_M15; // Timeframe da estratégia
input string InpSymbol       = "";       // Símbolo (vazio = símbolo do gráfico, ex.: EURUSD)

//--- Inputs: Estratégia
input group "=== Estratégia ==="
input int    InpFastEMA      = 9;        // EMA rápida
input int    InpSlowEMA      = 21;       // EMA lenta
input int    InpRSIPeriod    = 14;       // Período do RSI
input double InpRSIBuyLevel  = 50.0;     // Compra só se RSI > este valor
input double InpRSISellLevel = 50.0;     // Venda só se RSI < este valor

//--- Inputs: Gestão de risco
input group "=== Gestão de risco ==="
input int    InpATRPeriod    = 14;       // Período do ATR
input double InpSL_ATR       = 1.5;      // Stop loss em múltiplos do ATR
input double InpTP_ATR       = 2.0;      // Take profit em múltiplos do ATR
input int    InpMaxSpreadPoints = 30;    // Spread máximo aceito (em pontos)

//--- Inputs: Horário de operação
input group "=== Horário de operação ==="
input int    InpStartHour    = 0;        // Hora inicial (0-23)
input int    InpEndHour      = 23;       // Hora final (0-23)

//--- Handles dos indicadores
int handleFastEMA = INVALID_HANDLE;
int handleSlowEMA = INVALID_HANDLE;
int handleRSI     = INVALID_HANDLE;
int handleATR     = INVALID_HANDLE;

string tradeSymbol = "";

//+------------------------------------------------------------------+
//| Retorna o símbolo a operar                                        |
//+------------------------------------------------------------------+
string GetTradeSymbol()
{
   if(InpSymbol == "")
      return _Symbol;
   return InpSymbol;
}

//+------------------------------------------------------------------+
//| Verifica se está dentro do horário de operação                    |
//+------------------------------------------------------------------+
bool IsTradingTime()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   int hour = dt.hour;

   if(InpStartHour <= InpEndHour)
      return (hour >= InpStartHour && hour <= InpEndHour);

   // Janela que cruza a meia-noite (ex.: 22h às 2h)
   return (hour >= InpStartHour || hour <= InpEndHour);
}

//+------------------------------------------------------------------+
//| Verifica se já existe uma posição aberta deste robô               |
//+------------------------------------------------------------------+
bool HasOpenPosition()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != tradeSymbol)
         continue;
      if(PositionGetInteger(POSITION_MAGIC) != (long)InpMagic)
         continue;
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| Calcula o lote pelo risco (1% do saldo, por padrão)               |
//| Se InpFixedLot > 0, usa o lote fixo.                              |
//+------------------------------------------------------------------+
double CalculateLot(double slPrice, double entryPrice)
{
   double volumeMin  = SymbolInfoDouble(tradeSymbol, SYMBOL_VOLUME_MIN);
   double volumeMax  = SymbolInfoDouble(tradeSymbol, SYMBOL_VOLUME_MAX);
   double volumeStep = SymbolInfoDouble(tradeSymbol, SYMBOL_VOLUME_STEP);
   if(volumeStep <= 0)
      volumeStep = 0.01;
   if(volumeMin <= 0)
      volumeMin = 0.01;
   if(volumeMax <= 0)
      volumeMax = InpMaxLot;

   // Lote fixo, quando configurado
   if(InpFixedLot > 0)
   {
      double lot = MathFloor(InpFixedLot / volumeStep) * volumeStep;
      lot = MathMax(volumeMin, MathMin(lot, MathMin(volumeMax, InpMaxLot)));
      return NormalizeDouble(lot, 2);
   }

   // Lote por risco: quanto dinheiro posso perder nesta operação?
   double balance    = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskMoney  = balance * InpRiskPercent / 100.0;
   if(riskMoney <= 0)
      return volumeMin;

   double point      = SymbolInfoDouble(tradeSymbol, SYMBOL_POINT);
   double tickValue  = SymbolInfoDouble(tradeSymbol, SYMBOL_TRADE_TICK_VALUE);
   double tickSize   = SymbolInfoDouble(tradeSymbol, SYMBOL_TRADE_TICK_SIZE);
   if(point <= 0 || tickValue <= 0 || tickSize <= 0)
      return volumeMin;

   double slDistance = MathAbs(entryPrice - slPrice);
   if(slDistance <= 0)
      return volumeMin;

   // Perda por 1 lote se o stop for atingido:
   // nº de ticks até o stop x valor de cada tick
   double lossPerLot = (slDistance / tickSize) * tickValue;
   if(lossPerLot <= 0)
      return volumeMin;

   double lot = riskMoney / lossPerLot;
   lot = MathFloor(lot / volumeStep) * volumeStep;
   lot = MathMax(volumeMin, MathMin(lot, MathMin(volumeMax, InpMaxLot)));
   return NormalizeDouble(lot, 2);
}

//+------------------------------------------------------------------+
//| Inicialização                                                     |
//+------------------------------------------------------------------+
int OnInit()
{
   tradeSymbol = GetTradeSymbol();

   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(10);
   trade.SetTypeFillingBySymbol(tradeSymbol);

   if(InpFastEMA >= InpSlowEMA)
   {
      Print("BotTrader_Muse: a EMA rápida deve ser menor que a EMA lenta.");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(InpRiskPercent <= 0 || InpRiskPercent > 5.0)
   {
      Print("BotTrader_Muse: risco por operação deve ser maior que 0 e no máximo 5%.");
      return INIT_PARAMETERS_INCORRECT;
   }

   handleFastEMA = iMA(tradeSymbol, InpTimeframe, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   handleSlowEMA = iMA(tradeSymbol, InpTimeframe, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   handleRSI     = iRSI(tradeSymbol, InpTimeframe, InpRSIPeriod, PRICE_CLOSE);
   handleATR     = iATR(tradeSymbol, InpTimeframe, InpATRPeriod);

   if(handleFastEMA == INVALID_HANDLE || handleSlowEMA == INVALID_HANDLE ||
      handleRSI == INVALID_HANDLE || handleATR == INVALID_HANDLE)
   {
      Print("BotTrader_Muse: não foi possível criar os indicadores. Erro: ", GetLastError());
      return INIT_FAILED;
   }

   Print("BotTrader_Muse iniciado. Símbolo: ", tradeSymbol,
         " | Timeframe: ", EnumToString(InpTimeframe),
         " | Risco: ", DoubleToString(InpRiskPercent, 2), "% por operação.");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Libera os indicadores ao remover o robô                           |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(handleFastEMA != INVALID_HANDLE) IndicatorRelease(handleFastEMA);
   if(handleSlowEMA != INVALID_HANDLE) IndicatorRelease(handleSlowEMA);
   if(handleRSI     != INVALID_HANDLE) IndicatorRelease(handleRSI);
   if(handleATR     != INVALID_HANDLE) IndicatorRelease(handleATR);
}

//+------------------------------------------------------------------+
//| Executa a cada tick — só avalia no fechamento de uma nova vela     |
//+------------------------------------------------------------------+
void OnTick()
{
   //--- Só avalia uma vez por vela (evita sinais repetidos no mesmo candle)
   static datetime lastBarTime = 0;
   datetime currentBarTime = iTime(tradeSymbol, InpTimeframe, 0);
   if(currentBarTime == lastBarTime)
      return;
   lastBarTime = currentBarTime;

   if(!IsTradingTime())
      return;

   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
   {
      Print("BotTrader_Muse: trading não permitido no terminal. Verifique se o AutoTrading está ativo.");
      return;
   }

   //--- Não abre nova posição se já houver uma deste robô
   if(HasOpenPosition())
      return;

   //--- Evita operar com spread muito alto
   long spread = SymbolInfoInteger(tradeSymbol, SYMBOL_SPREAD);
   if(spread > InpMaxSpreadPoints)
      return;

   //--- Lê os indicadores (índice 1 = última vela fechada, 2 = anterior)
   double fast[], slow[], rsi[], atr[];
   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);
   ArraySetAsSeries(rsi, true);
   ArraySetAsSeries(atr, true);

   if(CopyBuffer(handleFastEMA, 0, 0, 3, fast) < 3 ||
      CopyBuffer(handleSlowEMA, 0, 0, 3, slow) < 3 ||
      CopyBuffer(handleRSI,     0, 0, 3, rsi)  < 3 ||
      CopyBuffer(handleATR,     0, 0, 3, atr)  < 3)
   {
      Print("BotTrader_Muse: dados dos indicadores ainda não disponíveis.");
      return;
   }

   double atrValue = atr[1];
   if(atrValue <= 0)
      return;

   //--- Sinal de compra: EMA rápida cruzou para cima da lenta + RSI > 50
   bool buySignal  = (fast[1] > slow[1] && fast[2] <= slow[2] && rsi[1] > InpRSIBuyLevel);
   //--- Sinal de venda: EMA rápida cruzou para baixo da lenta + RSI < 50
   bool sellSignal = (fast[1] < slow[1] && fast[2] >= slow[2] && rsi[1] < InpRSISellLevel);

   if(!buySignal && !sellSignal)
      return;

   int    digits = (int)SymbolInfoInteger(tradeSymbol, SYMBOL_DIGITS);
   double ask    = SymbolInfoDouble(tradeSymbol, SYMBOL_ASK);
   double bid    = SymbolInfoDouble(tradeSymbol, SYMBOL_BID);

   double sl = 0, tp = 0, lot = 0;

   if(buySignal)
   {
      sl  = NormalizeDouble(ask - InpSL_ATR * atrValue, digits);
      tp  = NormalizeDouble(ask + InpTP_ATR * atrValue, digits);
      lot = CalculateLot(sl, ask);

      // Nunca opera sem stop
      if(sl <= 0 || tp <= 0 || lot <= 0)
         return;

      if(!trade.Buy(lot, tradeSymbol, ask, sl, tp, "Muse EMA+RSI"))
         Print("BotTrader_Muse: falha na compra. Erro: ", GetLastError(),
               " | Retcode: ", trade.ResultRetcode(),
               " | ", trade.ResultRetcodeDescription());
      else
         Print("BotTrader_Muse: COMPRA aberta. Lote: ", DoubleToString(lot, 2),
               " | SL: ", DoubleToString(sl, digits),
               " | TP: ", DoubleToString(tp, digits),
               " | RSI: ", DoubleToString(rsi[1], 1));
   }
   else if(sellSignal)
   {
      sl  = NormalizeDouble(bid + InpSL_ATR * atrValue, digits);
      tp  = NormalizeDouble(bid - InpTP_ATR * atrValue, digits);
      lot = CalculateLot(sl, bid);

      // Nunca opera sem stop
      if(sl <= 0 || tp <= 0 || lot <= 0)
         return;

      if(!trade.Sell(lot, tradeSymbol, bid, sl, tp, "Muse EMA+RSI"))
         Print("BotTrader_Muse: falha na venda. Erro: ", GetLastError(),
               " | Retcode: ", trade.ResultRetcode(),
               " | ", trade.ResultRetcodeDescription());
      else
         Print("BotTrader_Muse: VENDA aberta. Lote: ", DoubleToString(lot, 2),
               " | SL: ", DoubleToString(sl, digits),
               " | TP: ", DoubleToString(tp, digits),
               " | RSI: ", DoubleToString(rsi[1], 1));
   }
}
//+------------------------------------------------------------------+
