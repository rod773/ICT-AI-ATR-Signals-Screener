//+------------------------------------------------------------------+
//|                                        ICT_AI_ATR_Screener.mq5 |
//|                                    ICT AI ATR Signals Screener  |
//|                                              [TradingFinder]    |
//+------------------------------------------------------------------+
#property copyright "TradingFinder"
#property link      ""
#property version   "1.00"
#property description "ICT AI ATR Signals Screener - Multi-Symbol Screener"
#property indicator_chart_window
#property indicator_buffers 5
#property indicator_plots 4

#property indicator_label1  "MA"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrDodgerBlue
#property indicator_width1  2

#property indicator_label2  "Upper Band"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrLimeGreen
#property indicator_width2  1

#property indicator_label3  "Lower Band"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrRed
#property indicator_width3  1

#property indicator_label4  "Band Fill"
#property indicator_type4   DRAW_FILLING
#property indicator_color4  clrGray
#property indicator_width4  1

//+------------------------------------------------------------------+
//| Input Parameters                                                 |
//+------------------------------------------------------------------+
input string Inp_MA_Type       = "EMA";        // Moving Average Type (EMA,SMA,RMA,WMA,HMA)
input int    Inp_MA_Period     = 50;           // Moving Average Period
input int    Inp_ATR_Period    = 14;           // ATR Period
input double Inp_ATR_Multiplier = 2.0;         // ATR Multiplier
input int    Inp_Smooth_Period = 1;            // Smooth Period
input int    Inp_Signal_Gap    = 5;            // Signal Gap (bars)

input bool   Inp_Show_Table    = true;         // Table on Chart
input int    Inp_Num_Symbols   = 10;           // Number of Symbols (10-20)
input string Inp_Table_Mode    = "Extended";   // Table Mode (Basic,Extended)
input string Inp_Tbl_Size      = "small";      // Table Size
input string Inp_Tbl_Pos       = "bottom_center"; // Table Position

input string Inp_S1_Sym = "XAUUSD"; input string Inp_S1_TF = "60";
input string Inp_S2_Sym = "BTCUSD"; input string Inp_S2_TF = "60";
input string Inp_S3_Sym = "EURUSD"; input string Inp_S3_TF = "60";
input string Inp_S4_Sym = "GBPUSD"; input string Inp_S4_TF = "60";
input string Inp_S5_Sym = "USDJPY"; input string Inp_S5_TF = "60";
input string Inp_S6_Sym = "AAPL";   input string Inp_S6_TF = "60";
input string Inp_S7_Sym = "SPX";    input string Inp_S7_TF = "60";
input string Inp_S8_Sym = "ETHUSD"; input string Inp_S8_TF = "60";
input string Inp_S9_Sym = "XAGUSD"; input string Inp_S9_TF = "60";
input string Inp_S10_Sym= "AUDUSD"; input string Inp_S10_TF = "60";

input bool   Inp_Alert_Enabled = true;         // Enable Alerts
input string Inp_Alert_Freq    = "Once Per Bar"; // Alert Frequency

//+------------------------------------------------------------------+
//| Indicator Buffers                                                |
//+------------------------------------------------------------------+
double ExtMABuffer[];
double ExtUpperBuffer[];
double ExtLowerBuffer[];
double ExtFillUpperBuffer[];
double ExtFillLowerBuffer[];

//+------------------------------------------------------------------+
//| Indicator handles                                                |
//+------------------------------------------------------------------+
int hMA = INVALID_HANDLE;
int hATR = INVALID_HANDLE;

//+------------------------------------------------------------------+
//| Multi-symbol handles                                             |
//+------------------------------------------------------------------+
int hMASymbols[20];
int hATRSymbols[20];

//+------------------------------------------------------------------+
//| Global variables                                                 |
//+------------------------------------------------------------------+
string   gSymbols[20];
ENUM_TIMEFRAMES gTimeframes[20];
string   gTFStr[20];
int      gLastSignalBar;
bool     gObjectsCreated;

//+------------------------------------------------------------------+
//| String to ENUM_TIMEFRAMES                                        |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES StrToTF(string tf) {
         if (tf == "1")    return PERIOD_M1;
   else if (tf == "5")    return PERIOD_M5;
   else if (tf == "15")   return PERIOD_M15;
   else if (tf == "30")   return PERIOD_M30;
   else if (tf == "60")   return PERIOD_H1;
   else if (tf == "240")  return PERIOD_H4;
   else if (tf == "D"  || tf == "1440")  return PERIOD_D1;
   else if (tf == "W"  || tf == "10080") return PERIOD_W1;
   else if (tf == "MN" || tf == "43200") return PERIOD_MN1;
   return PERIOD_H1;
}

//+------------------------------------------------------------------+
//| MA Type to method                                                |
//+------------------------------------------------------------------+
ENUM_MA_METHOD MATypeToMethod(string type) {
         if (type == "SMA") return MODE_SMA;
   else if (type == "EMA") return MODE_EMA;
   else if (type == "RMA") return MODE_SMMA;
   else if (type == "WMA") return MODE_LWMA;
   return MODE_EMA;
}

//+------------------------------------------------------------------+
//| Is HMA type?                                                     |
//+------------------------------------------------------------------+
bool IsHMA() {
   return Inp_MA_Type == "HMA";
}

//+------------------------------------------------------------------+
//| Calculate WMA on array slice                                     |
//+------------------------------------------------------------------+
double WMA(const double &arr[], int period, int start, int totalSize) {
   if (period <= 1) return arr[start];
   if (start + period > totalSize) return arr[start];
   double sum = 0, wsum = 0;
   for (int i = 0; i < period; i++) {
      double w = period - i;
      sum += arr[start + i] * w;
      wsum += w;
   }
   return wsum > 0 ? sum / wsum : arr[start];
}

//+------------------------------------------------------------------+
//| Calculate font size from table size string                       |
//+------------------------------------------------------------------+
int FontSize(string sz) {
         if (sz == "tiny")   return 7;
   else if (sz == "small")  return 9;
   else if (sz == "normal") return 11;
   else if (sz == "large")  return 13;
   else if (sz == "huge")   return 15;
   return 9;
}

//+------------------------------------------------------------------+
//| Calculate cell height from font size                             |
//+------------------------------------------------------------------+
int CellHeight(int fs) {
   return fs + 8;
}

//+------------------------------------------------------------------+
//| Calculate cell width                                             |
//+------------------------------------------------------------------+
int CellWidth(bool isExtended) {
   return isExtended ? 80 : 90;
}

//+------------------------------------------------------------------+
//| Get corner and X/Y offsets for table position                    |
//+------------------------------------------------------------------+
void GetTablePosition(int &corner, int &xOff, int &yOff, int totalW, int totalH) {
   corner = CORNER_LEFT_UPPER;
   xOff = 5;
   yOff = 5;

   if (Inp_Tbl_Pos == "top_center" || Inp_Tbl_Pos == "middle_center" || Inp_Tbl_Pos == "bottom_center") {
      long cw = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      xOff = (int)((cw - totalW) / 2);
      if (xOff < 0) xOff = 0;
   }

   if (Inp_Tbl_Pos == "bottom_center" || Inp_Tbl_Pos == "bottom_left" || Inp_Tbl_Pos == "bottom_right")
      corner = CORNER_LEFT_LOWER;
   else if (Inp_Tbl_Pos == "top_right" || Inp_Tbl_Pos == "middle_right" || Inp_Tbl_Pos == "bottom_right")
      corner = CORNER_RIGHT_UPPER;
   else
      corner = CORNER_LEFT_UPPER;
}

//+------------------------------------------------------------------+
//| Delete all table objects                                         |
//+------------------------------------------------------------------+
void DeleteTableObjects() {
   string prefix = "ICT_TBL_";
   for (int i = ObjectsTotal(0); i >= 0; i--) {
      string nm = ObjectName(0, i);
      if (StringSubstr(nm, 0, 8) == "ICT_TBL_")
         ObjectDelete(0, nm);
   }
}

//+------------------------------------------------------------------+
//| Draw/Update the screener table                                   |
//+------------------------------------------------------------------+
void DrawTable(int &signals[]) {
   if (!Inp_Show_Table) {
      if (gObjectsCreated) {
         DeleteTableObjects();
         gObjectsCreated = false;
      }
      return;
   }

   bool isExtended = (Inp_Table_Mode == "Extended");
   int fs = FontSize(Inp_Tbl_Size);
   int cH = CellHeight(fs);
   int cW = CellWidth(isExtended);
   int cols = isExtended ? 6 : 3;
   int rows = isExtended ? (int)MathCeil((double)Inp_Num_Symbols / 2.0) + 1 : Inp_Num_Symbols + 1;

   int totalW = cols * cW + 10;
   int totalH = rows * cH + 10;

   int corner, xOff, yOff;
   GetTablePosition(corner, xOff, yOff, totalW, totalH);

   gObjectsCreated = true;
   string prefix = "ICT_TBL_";

   string headers[6];
   if (isExtended) {
      headers[0] = "Symbol"; headers[1] = "TF"; headers[2] = "Signal";
      headers[3] = "Symbol"; headers[4] = "TF"; headers[5] = "Signal";
   } else {
      headers[0] = "Symbol"; headers[1] = "TF"; headers[2] = "Signal";
   }

   for (int c = 0; c < cols; c++) {
      int x = xOff + c * cW;
      int y = (corner == CORNER_LEFT_LOWER || corner == CORNER_RIGHT_LOWER) ? yOff : yOff;

      string bgName = prefix + "BG_H_" + IntegerToString(c);
      string txName = prefix + "TXT_H_" + IntegerToString(c);

      if (ObjectFind(0, bgName) < 0) {
         ObjectCreate(0, bgName, OBJ_RECTANGLE_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bgName, OBJPROP_CORNER, corner);
         ObjectSetInteger(0, bgName, OBJPROP_XSIZE, cW);
         ObjectSetInteger(0, bgName, OBJPROP_YSIZE, cH);
         ObjectSetInteger(0, bgName, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      }
      ObjectSetInteger(0, bgName, OBJPROP_CORNER, corner);
      ObjectSetInteger(0, bgName, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, bgName, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, bgName, OBJPROP_XSIZE, cW);
      ObjectSetInteger(0, bgName, OBJPROP_YSIZE, cH);
      ObjectSetInteger(0, bgName, OBJPROP_BGCOLOR, clrDarkBlue);
      ObjectSetInteger(0, bgName, OBJPROP_COLOR, clrDarkBlue);

      if (ObjectFind(0, txName) < 0) {
         ObjectCreate(0, txName, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, txName, OBJPROP_CORNER, corner);
      }
      ObjectSetInteger(0, txName, OBJPROP_CORNER, corner);
      ObjectSetInteger(0, txName, OBJPROP_XDISTANCE, x + 2);
      ObjectSetInteger(0, txName, OBJPROP_YDISTANCE, y + 2);
      ObjectSetString(0, txName, OBJPROP_TEXT, headers[c]);
      ObjectSetInteger(0, txName, OBJPROP_FONTSIZE, fs);
      ObjectSetString(0, txName, OBJPROP_FONT, "Arial");
      ObjectSetInteger(0, txName, OBJPROP_COLOR, clrWhite);
   }

   for (int r = 0; r < Inp_Num_Symbols; r++) {
      if (isExtended) {
         int row = r / 2 + 1;
         int colOffset = (r % 2) * 3;

         for (int dc = 0; dc < 3; dc++) {
            int c = colOffset + dc;
            int x = xOff + c * cW;
            int y = (corner == CORNER_LEFT_LOWER || corner == CORNER_RIGHT_LOWER) ? yOff + row * cH : yOff + row * cH;

            string bgName = prefix + "BG_" + IntegerToString(row) + "_" + IntegerToString(c);
            string txName = prefix + "TXT_" + IntegerToString(row) + "_" + IntegerToString(c);

            color bg = clrDimGray;
            color tc = clrWhite;
            string txt = "";
            if (dc == 0) txt = gSymbols[r];
            else if (dc == 1) txt = gTFStr[r];
            else if (dc == 2) {
               if (signals[r] == 1) { txt = "BUY"; bg = clrGreen; tc = clrWhite; }
               else if (signals[r] == -1) { txt = "SELL"; bg = clrRed; tc = clrWhite; }
               else { txt = "--"; bg = clrGray; tc = clrWhite; }
            }

            DrawTableCell(bgName, txName, corner, x, y, cW, cH, txt, fs, bg, tc);
         }
      } else {
         int row = r + 1;
         for (int dc = 0; dc < 3; dc++) {
            int c = dc;
            int x = xOff + c * cW;
            int y = (corner == CORNER_LEFT_LOWER || corner == CORNER_RIGHT_LOWER) ? yOff + row * cH : yOff + row * cH;

            string bgName = prefix + "BG_" + IntegerToString(row) + "_" + IntegerToString(c);
            string txName = prefix + "TXT_" + IntegerToString(row) + "_" + IntegerToString(c);

            color bg = clrDimGray;
            color tc = clrWhite;
            string txt = "";
            if (dc == 0) txt = gSymbols[r];
            else if (dc == 1) txt = gTFStr[r];
            else if (dc == 2) {
               if (signals[r] == 1) { txt = "BUY"; bg = clrGreen; tc = clrWhite; }
               else if (signals[r] == -1) { txt = "SELL"; bg = clrRed; tc = clrWhite; }
               else { txt = "--"; bg = clrGray; tc = clrWhite; }
            }

            DrawTableCell(bgName, txName, corner, x, y, cW, cH, txt, fs, bg, tc);
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Draw a single table cell                                         |
//+------------------------------------------------------------------+
void DrawTableCell(string bgName, string txName, int corner, int x, int y, int w, int h, string txt, int fs, color bg, color tc) {
   if (ObjectFind(0, bgName) < 0) {
      ObjectCreate(0, bgName, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, bgName, OBJPROP_CORNER, corner);
      ObjectSetInteger(0, bgName, OBJPROP_XSIZE, w);
      ObjectSetInteger(0, bgName, OBJPROP_YSIZE, h);
      ObjectSetInteger(0, bgName, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, bgName, OBJPROP_COLOR, clrNONE);
   }
   ObjectSetInteger(0, bgName, OBJPROP_CORNER, corner);
   ObjectSetInteger(0, bgName, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, bgName, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, bgName, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, bgName, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, bgName, OBJPROP_BGCOLOR, bg);

   if (ObjectFind(0, txName) < 0) {
      ObjectCreate(0, txName, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, txName, OBJPROP_CORNER, corner);
   }
   ObjectSetInteger(0, txName, OBJPROP_CORNER, corner);
   ObjectSetInteger(0, txName, OBJPROP_XDISTANCE, x + 2);
   ObjectSetInteger(0, txName, OBJPROP_YDISTANCE, y + 2);
   ObjectSetString(0, txName, OBJPROP_TEXT, txt);
   ObjectSetInteger(0, txName, OBJPROP_FONTSIZE, fs);
   ObjectSetString(0, txName, OBJPROP_FONT, "Arial");
   ObjectSetInteger(0, txName, OBJPROP_COLOR, tc);
}

//+------------------------------------------------------------------+
//| Initialize symbol arrays and multi-symbol handles                |
//+------------------------------------------------------------------+
void InitSymbols() {
   string symInputs[20] = {Inp_S1_Sym, Inp_S2_Sym, Inp_S3_Sym, Inp_S4_Sym, Inp_S5_Sym,
                           Inp_S6_Sym, Inp_S7_Sym, Inp_S8_Sym, Inp_S9_Sym, Inp_S10_Sym};
   string tfInputs[20]  = {Inp_S1_TF, Inp_S2_TF, Inp_S3_TF, Inp_S4_TF, Inp_S5_TF,
                           Inp_S6_TF, Inp_S7_TF, Inp_S8_TF, Inp_S9_TF, Inp_S10_TF};

   int n = MathMin(Inp_Num_Symbols, 20);

   for (int i = 0; i < n; i++) {
      gSymbols[i] = symInputs[i];
      gTFStr[i] = tfInputs[i];
      gTimeframes[i] = StrToTF(tfInputs[i]);
   }

   // Create indicator handles for each symbol
   for (int i = 0; i < n; i++) {
      if (IsHMA()) {
         hMASymbols[i] = iMA(gSymbols[i], gTimeframes[i], Inp_MA_Period, 0, MODE_EMA, PRICE_CLOSE);
      } else {
         ENUM_MA_METHOD method = MATypeToMethod(Inp_MA_Type);
         hMASymbols[i] = iMA(gSymbols[i], gTimeframes[i], Inp_MA_Period, 0, method, PRICE_CLOSE);
      }
      hATRSymbols[i] = iATR(gSymbols[i], gTimeframes[i], Inp_ATR_Period);
   }
}

//+------------------------------------------------------------------+
//| Get signal for a symbol/timeframe pair using handles             |
//+------------------------------------------------------------------+
int GetSymbolSignal(int idx) {
   double maVal[2], atrVal[2];
   double high1[1], low1[1], close0[1], close1[1];

   if (CopyBuffer(hMASymbols[idx], 0, 0, 2, maVal) < 2) return 0;
   if (CopyBuffer(hATRSymbols[idx], 0, 0, 2, atrVal) < 2) return 0;

   if (CopyHigh(gSymbols[idx], gTimeframes[idx], 1, 1, high1) < 1) return 0;
   if (CopyLow(gSymbols[idx], gTimeframes[idx], 1, 1, low1) < 1) return 0;
   if (CopyClose(gSymbols[idx], gTimeframes[idx], 0, 1, close0) < 1) return 0;
   if (CopyClose(gSymbols[idx], gTimeframes[idx], 1, 1, close1) < 1) return 0;

   double maCur = maVal[0];
   double maPrev = maVal[1];
   double atrCur = atrVal[0];
   double atrPrev = atrVal[1];

   // Smooth ATR if needed
   if (Inp_Smooth_Period > 1) {
      double sumCur = 0, sumPrev = 0;
      double atrBuf[];
      for (int s = 0; s < Inp_Smooth_Period; s++) {
         if (CopyBuffer(hATRSymbols[idx], 0, s, 1, atrBuf) > 0) sumCur += atrBuf[0];
         if (CopyBuffer(hATRSymbols[idx], 0, s + 1, 1, atrBuf) > 0) sumPrev += atrBuf[0];
      }
      atrCur = sumCur / Inp_Smooth_Period;
      atrPrev = sumPrev / Inp_Smooth_Period;
   }

   double upperCur = maCur + atrCur * Inp_ATR_Multiplier;
   double lowerCur = maCur - atrCur * Inp_ATR_Multiplier;
   double upperPrev = maPrev + atrPrev * Inp_ATR_Multiplier;
   double lowerPrev = maPrev - atrPrev * Inp_ATR_Multiplier;

   if (high1[0] > upperPrev && close0[0] < upperCur) return 1;
   if (low1[0] < lowerPrev && close0[0] > lowerCur) return -1;

   return 0;
}

//+------------------------------------------------------------------+
//| Draw signal label on chart                                       |
//+------------------------------------------------------------------+
void DrawSignalLabel(bool isBuy, double price, datetime t) {
   string name = "ICT_SIG_" + (isBuy ? "BUY_" : "SELL_") + IntegerToString(t);
   if (ObjectFind(0, name) < 0) {
      ObjectCreate(0, name, OBJ_TEXT, 0, t, price);
      ObjectSetString(0, name, OBJPROP_TEXT, isBuy ? "BUY" : "SELL");
      ObjectSetInteger(0, name, OBJPROP_COLOR, isBuy ? clrLimeGreen : clrRed);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
      ObjectSetString(0, name, OBJPROP_FONT, "Arial Bold");
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, isBuy ? ANCHOR_TOP : ANCHOR_BOTTOM);
   }
}

//+------------------------------------------------------------------+
//| Clean old signal objects                                         |
//+------------------------------------------------------------------+
void CleanSignals(int keepBars) {
   datetime timeArr[];
   ArraySetAsSeries(timeArr, true);
   if (CopyTime(_Symbol, _Period, 0, keepBars, timeArr) < 1) return;
   datetime oldest = timeArr[keepBars - 1];

   for (int i = ObjectsTotal(0); i >= 0; i--) {
      string nm = ObjectName(0, i);
      if (StringSubstr(nm, 0, 8) == "ICT_SIG_") {
         datetime ot = (datetime)ObjectGetInteger(0, nm, OBJPROP_TIME);
         if (ot < oldest && ot > 0)
            ObjectDelete(0, nm);
      }
   }
}

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit() {
   SetIndexBuffer(0, ExtMABuffer, INDICATOR_DATA);
   SetIndexBuffer(1, ExtUpperBuffer, INDICATOR_DATA);
   SetIndexBuffer(2, ExtLowerBuffer, INDICATOR_DATA);
   SetIndexBuffer(3, ExtFillUpperBuffer, INDICATOR_DATA);
   SetIndexBuffer(4, ExtFillLowerBuffer, INDICATOR_DATA);

   PlotIndexSetInteger(3, PLOT_DRAW_TYPE, DRAW_FILLING);

   IndicatorSetString(INDICATOR_SHORTNAME, "ICT AI ATR Screener");

   // Create main chart indicator handles
   if (IsHMA()) {
      hMA = iMA(_Symbol, _Period, Inp_MA_Period, 0, MODE_EMA, PRICE_CLOSE);
   } else {
      hMA = iMA(_Symbol, _Period, Inp_MA_Period, 0, MATypeToMethod(Inp_MA_Type), PRICE_CLOSE);
   }
   hATR = iATR(_Symbol, _Period, Inp_ATR_Period);

   if (hMA == INVALID_HANDLE || hATR == INVALID_HANDLE) {
      Print("Failed to create indicator handles");
      return INIT_FAILED;
   }

   gObjectsCreated = false;
   gLastSignalBar = -1;

   InitSymbols();

   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason) {
   DeleteTableObjects();

   for (int i = ObjectsTotal(0); i >= 0; i--) {
      string nm = ObjectName(0, i);
      if (StringSubstr(nm, 0, 8) == "ICT_SIG_")
         ObjectDelete(0, nm);
   }

   if (hMA != INVALID_HANDLE) IndicatorRelease(hMA);
   if (hATR != INVALID_HANDLE) IndicatorRelease(hATR);
   for (int i = 0; i < Inp_Num_Symbols; i++) {
      if (hMASymbols[i] != INVALID_HANDLE) IndicatorRelease(hMASymbols[i]);
      if (hATRSymbols[i] != INVALID_HANDLE) IndicatorRelease(hATRSymbols[i]);
   }
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[]) {

   if (rates_total < MathMax(Inp_MA_Period, Inp_ATR_Period) + 5) return 0;

   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   ArraySetAsSeries(time, true);

   int start = prev_calculated > 1 ? prev_calculated - 2 : 2;
   if (start < 2) start = 2;
   if (start >= rates_total) start = rates_total - 1;

   //--- Copy MA and ATR data for the main chart
   double maBuf[], atrBuf[];
   ArrayResize(maBuf, rates_total);
   ArrayResize(atrBuf, rates_total);

   if (CopyBuffer(hMA, 0, 0, rates_total, maBuf) < rates_total) return 0;
   if (CopyBuffer(hATR, 0, 0, rates_total, atrBuf) < rates_total) return 0;

   ArraySetAsSeries(maBuf, true);
   ArraySetAsSeries(atrBuf, true);

   //--- Smooth ATR if needed
   double atrSmooth[];
   ArrayResize(atrSmooth, rates_total);
   if (Inp_Smooth_Period > 1) {
      for (int i = 0; i < rates_total; i++) {
         if (i > rates_total - Inp_Smooth_Period) {
            atrSmooth[i] = atrBuf[i];
            continue;
         }
         double s = 0;
         for (int j = 0; j < Inp_Smooth_Period; j++) s += atrBuf[i + j];
         atrSmooth[i] = s / Inp_Smooth_Period;
      }
   } else {
      for (int i = 0; i < rates_total; i++) atrSmooth[i] = atrBuf[i];
   }

   //--- For HMA, we need custom calculation
   if (IsHMA()) {
      int half = Inp_MA_Period / 2;
      int sqrtP = (int)MathSqrt(Inp_MA_Period);
      if (sqrtP < 1) sqrtP = 1;

      double wmaHalf[], wmaFull[], diff[];
      ArrayResize(wmaHalf, rates_total);
      ArrayResize(wmaFull, rates_total);
      ArrayResize(diff, rates_total);

      for (int i = 0; i < rates_total - Inp_MA_Period; i++) {
         wmaHalf[i] = WMA(close, half, i, rates_total);
         wmaFull[i] = WMA(close, Inp_MA_Period, i, rates_total);
         diff[i] = 2 * wmaHalf[i] - wmaFull[i];
      }
      for (int i = 0; i < rates_total - sqrtP; i++) {
         ExtMABuffer[i] = WMA(diff, sqrtP, i, rates_total);
      }
      for (int i = rates_total - sqrtP; i < rates_total; i++) {
         ExtMABuffer[i] = close[i];
      }
   } else {
      for (int i = 0; i < rates_total; i++) {
         ExtMABuffer[i] = maBuf[i];
      }
   }

   //--- Calculate bands
   for (int i = 0; i < rates_total; i++) {
      if (i >= rates_total - MathMax(Inp_MA_Period, Inp_ATR_Period)) {
         ExtUpperBuffer[i] = EMPTY_VALUE;
         ExtLowerBuffer[i] = EMPTY_VALUE;
         ExtFillUpperBuffer[i] = EMPTY_VALUE;
         ExtFillLowerBuffer[i] = EMPTY_VALUE;
         continue;
      }
      ExtUpperBuffer[i] = ExtMABuffer[i] + atrSmooth[i] * Inp_ATR_Multiplier;
      ExtLowerBuffer[i] = ExtMABuffer[i] - atrSmooth[i] * Inp_ATR_Multiplier;
      ExtFillUpperBuffer[i] = ExtUpperBuffer[i];
      ExtFillLowerBuffer[i] = ExtLowerBuffer[i];
   }

   //--- Check for signals on bar 0/1
   int currBar = rates_total - 1;
   if (currBar - gLastSignalBar >= Inp_Signal_Gap) {
      if (rates_total > 1) {
         double prevHigh = high[1];
         double prevLow = low[1];
         double currClose = close[0];
         double prevUpper = ExtUpperBuffer[1];
         double prevLower = ExtLowerBuffer[1];
         double currUpper = ExtUpperBuffer[0];
         double currLower = ExtLowerBuffer[0];

         if (prevHigh > prevUpper && currClose < currUpper) {
            gLastSignalBar = currBar;
            DrawSignalLabel(true, low[0] - 5 * _Point, time[0]);
            if (Inp_Alert_Enabled)
               Alert("ICT AI ATR BUY: ", _Symbol, " @ ", currClose);
         } else if (prevLow < prevLower && currClose > currLower) {
            gLastSignalBar = currBar;
            DrawSignalLabel(false, high[0] + 5 * _Point, time[0]);
            if (Inp_Alert_Enabled)
               Alert("ICT AI ATR SELL: ", _Symbol, " @ ", currClose);
         }
      }
   }

   //--- Update multi-symbol table
   int sigArr[20];
   for (int i = 0; i < Inp_Num_Symbols; i++) {
      sigArr[i] = GetSymbolSignal(i);
   }
   DrawTable(sigArr);

   //--- Clean old signal labels
   CleanSignals(100);

   return rates_total;
}
//+------------------------------------------------------------------+
