//+------------------------------------------------------------------+
//|                                        ICT_AI_ATR_Screener.mq4 |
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
//| Global variables                                                 |
//+------------------------------------------------------------------+
string   gSymbols[20];
int      gTimeframes[20];
string   gTFStr[20];
datetime gLastBuyTime;
datetime gLastSellTime;
int      gLastSignalBar;
bool     gObjectsCreated;

//+------------------------------------------------------------------+
//| String to ENUM_TIMEFRAMES                                        |
//+------------------------------------------------------------------+
int StrToTF(string tf) {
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
int MATypeToMethod(string type) {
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
double WMA(const double &arr[], int period, int start) {
   if (period <= 1) return arr[start];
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
   
   if (Inp_Tbl_Pos == "top_left") {
      corner = CORNER_LEFT_UPPER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "top_center") {
      corner = CORNER_LEFT_UPPER; xOff = 5; yOff = 5; // Centered via xOff later
   } else if (Inp_Tbl_Pos == "top_right") {
      corner = CORNER_RIGHT_UPPER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "middle_left") {
      corner = CORNER_LEFT_UPPER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "middle_center") {
      corner = CORNER_LEFT_UPPER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "middle_right") {
      corner = CORNER_RIGHT_UPPER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "bottom_left") {
      corner = CORNER_LEFT_LOWER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "bottom_center") {
      corner = CORNER_LEFT_LOWER; xOff = 5; yOff = 5;
   } else if (Inp_Tbl_Pos == "bottom_right") {
      corner = CORNER_RIGHT_LOWER; xOff = 5; yOff = 5;
   }
}

//+------------------------------------------------------------------+
//| Delete all table objects                                         |
//+------------------------------------------------------------------+
void DeleteTableObjects() {
   string prefix = "ICT_TBL_";
   for (int i = 0; i < 200; i++) {
      string bgName = prefix + "BG_" + IntegerToString(i);
      string txName = prefix + "TXT_" + IntegerToString(i);
      ObjectDelete(0, bgName);
      ObjectDelete(0, txName);
   }
}

//+------------------------------------------------------------------+
//| Draw/Update the screener table                                   |
//+------------------------------------------------------------------+
void DrawTable(int signals[]) {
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
   
   // For centering, we'd need chart width/height. Let's use simple positioning.
   int corner, xOff, yOff;
   GetTablePosition(corner, xOff, yOff, totalW, totalH);
   
   // Center X for top_center, middle_center, bottom_center
   if (Inp_Tbl_Pos == "top_center" || Inp_Tbl_Pos == "middle_center" || Inp_Tbl_Pos == "bottom_center") {
      long cw = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      xOff = (int)((cw - totalW) / 2);
      if (xOff < 0) xOff = 0;
   }
   
   gObjectsCreated = true;
   
   // Helper to set OBJ properties
   string prefix = "ICT_TBL_";
   
   // Draw header row
   string headers[6];
   if (isExtended) {
      headers[0] = "Symbol"; headers[1] = "TF"; headers[2] = "Signal";
      headers[3] = "Symbol"; headers[4] = "TF"; headers[5] = "Signal";
   } else {
      headers[0] = "Symbol"; headers[1] = "TF"; headers[2] = "Signal";
   }
   
   for (int c = 0; c < cols; c++) {
      int x = xOff + c * cW;
      int y = yOff;
      
      string bgName = prefix + "BG_H_" + IntegerToString(c);
      string txName = prefix + "TXT_H_" + IntegerToString(c);
      
      if (ObjectFind(0, bgName) < 0) {
         ObjectCreate(0, bgName, OBJ_RECTANGLE_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bgName, OBJPROP_CORNER, corner);
         ObjectSetInteger(0, bgName, OBJPROP_XDISTANCE, x);
         ObjectSetInteger(0, bgName, OBJPROP_YDISTANCE, y);
         ObjectSetInteger(0, bgName, OBJPROP_XSIZE, cW);
         ObjectSetInteger(0, bgName, OBJPROP_YSIZE, cH);
         ObjectSetInteger(0, bgName, OBJPROP_BGCOLOR, clrDarkBlue);
         ObjectSetInteger(0, bgName, OBJPROP_COLOR, clrDarkBlue);
         ObjectSetInteger(0, bgName, OBJPROP_BORDER_TYPE, BORDER_FLAT);
         ObjectSetInteger(0, bgName, OBJPROP_WIDTH, 1);
      }
      ObjectSetInteger(0, bgName, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, bgName, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, bgName, OBJPROP_XSIZE, cW);
      ObjectSetInteger(0, bgName, OBJPROP_YSIZE, cH);
      
      if (ObjectFind(0, txName) < 0) {
         ObjectCreate(0, txName, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, txName, OBJPROP_CORNER, corner);
         ObjectSetInteger(0, txName, OBJPROP_XDISTANCE, x + 2);
         ObjectSetInteger(0, txName, OBJPROP_YDISTANCE, y + 2);
      }
      ObjectSetInteger(0, txName, OBJPROP_XDISTANCE, x + 2);
      ObjectSetInteger(0, txName, OBJPROP_YDISTANCE, y + 2);
      ObjectSetText(txName, headers[c], fs, "Arial", clrWhite);
   }
   
   // Draw data rows
   for (int r = 0; r < Inp_Num_Symbols; r++) {
      int dispRow = isExtended ? r / 2 + 1 : r + 1;
      int dispCol = isExtended ? (r % 2) * 3 : 0;
      
      if (isExtended && r % 2 == 0) {
         // For col 0,1,2 of this row
         for (int dc = 0; dc < 3; dc++) {
            int c = dc;
            int idx = r;
            int x = xOff + c * cW;
            int y = yOff + dispRow * cH;
            
            string bgName = prefix + "BG_" + IntegerToString(dispRow) + "_" + IntegerToString(c);
            string txName = prefix + "TXT_" + IntegerToString(dispRow) + "_" + IntegerToString(c);
            
            color bg = clrDarkGray;
            color tc = clrWhite;
            string txt = "";
            if (dc == 0) { txt = gSymbols[idx]; bg = clrDimGray; }
            else if (dc == 1) { txt = gTFStr[idx]; bg = clrDimGray; }
            else if (dc == 2) {
               if (signals[idx] == 1) { txt = "BUY"; bg = clrGreen; tc = clrWhite; }
               else if (signals[idx] == -1) { txt = "SELL"; bg = clrRed; tc = clrWhite; }
               else { txt = "--"; bg = clrGray; tc = clrWhite; }
            }
            
            DrawTableCell(bgName, txName, corner, x, y, cW, cH, txt, fs, bg, tc);
         }
      } else if (isExtended && r % 2 == 1) {
         for (int dc = 0; dc < 3; dc++) {
            int c = dc + 3;
            int idx = r;
            int x = xOff + c * cW;
            int y = yOff + dispRow * cH;
            
            string bgName = prefix + "BG_" + IntegerToString(dispRow) + "_" + IntegerToString(c);
            string txName = prefix + "TXT_" + IntegerToString(dispRow) + "_" + IntegerToString(c);
            
            color bg = clrDarkGray;
            color tc = clrWhite;
            string txt = "";
            if (dc == 0) { txt = gSymbols[idx]; bg = clrDimGray; }
            else if (dc == 1) { txt = gTFStr[idx]; bg = clrDimGray; }
            else if (dc == 2) {
               if (signals[idx] == 1) { txt = "BUY"; bg = clrGreen; tc = clrWhite; }
               else if (signals[idx] == -1) { txt = "SELL"; bg = clrRed; tc = clrWhite; }
               else { txt = "--"; bg = clrGray; tc = clrWhite; }
            }
            
            DrawTableCell(bgName, txName, corner, x, y, cW, cH, txt, fs, bg, tc);
         }
      } else if (!isExtended) {
         for (int dc = 0; dc < 3; dc++) {
            int c = dc;
            int idx = r;
            int x = xOff + c * cW;
            int y = yOff + (r + 1) * cH;
            
            string bgName = prefix + "BG_" + IntegerToString(r + 1) + "_" + IntegerToString(c);
            string txName = prefix + "TXT_" + IntegerToString(r + 1) + "_" + IntegerToString(c);
            
            color bg = clrDarkGray;
            color tc = clrWhite;
            string txt = "";
            if (dc == 0) { txt = gSymbols[idx]; bg = clrDimGray; }
            else if (dc == 1) { txt = gTFStr[idx]; bg = clrDimGray; }
            else if (dc == 2) {
               if (signals[idx] == 1) { txt = "BUY"; bg = clrGreen; tc = clrWhite; }
               else if (signals[idx] == -1) { txt = "SELL"; bg = clrRed; tc = clrWhite; }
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
      ObjectSetInteger(0, bgName, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, bgName, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, bgName, OBJPROP_XSIZE, w);
      ObjectSetInteger(0, bgName, OBJPROP_YSIZE, h);
      ObjectSetInteger(0, bgName, OBJPROP_COLOR, clrNONE);
      ObjectSetInteger(0, bgName, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, bgName, OBJPROP_WIDTH, 1);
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
      ObjectSetInteger(0, txName, OBJPROP_XDISTANCE, x + 2);
      ObjectSetInteger(0, txName, OBJPROP_YDISTANCE, y + 2);
   }
   ObjectSetInteger(0, txName, OBJPROP_CORNER, corner);
   ObjectSetInteger(0, txName, OBJPROP_XDISTANCE, x + 2);
   ObjectSetInteger(0, txName, OBJPROP_YDISTANCE, y + 2);
   ObjectSetText(txName, txt, fs, "Arial", tc);
}

//+------------------------------------------------------------------+
//| Calculate ATR at a given index (RMA of TR)                      |
//+------------------------------------------------------------------+
double CalcATR(int shift, const double &high[], const double &low[], const double &close[]) {
   if (shift + Inp_ATR_Period >= ArraySize(high)) return 0;
   // Calculate TR for the initial period to get first ATR
   double tr[];
   ArrayResize(tr, Inp_ATR_Period + 1);
   for (int i = 0; i <= Inp_ATR_Period; i++) {
      int idx = shift + i;
      double h = high[idx];
      double l = low[idx];
      double pc = close[idx + 1];
      tr[i] = MathMax(h - l, MathMax(MathAbs(h - pc), MathAbs(l - pc)));
   }
   double atr = 0;
   for (int i = 1; i <= Inp_ATR_Period; i++) {
      atr += tr[i];
   }
   atr /= Inp_ATR_Period;
   // RMA recurrence
   for (int i = Inp_ATR_Period - 1; i >= 0; i--) {
      atr = (atr * (Inp_ATR_Period - 1) + tr[i]) / Inp_ATR_Period;
   }
   return atr;
}

//+------------------------------------------------------------------+
//| Calculate MA for a given shift (all types)                      |
//+------------------------------------------------------------------+
double CalcMA(int shift, const double &close[]) {
   if (IsHMA()) {
      // HMA is calculated separately in bulk
      return 0;
   }
   int method = MATypeToMethod(Inp_MA_Type);
   return iMA(_Symbol, _Period, Inp_MA_Period, 0, method, PRICE_CLOSE, shift);
}

//+------------------------------------------------------------------+
//| Get signal for a symbol/timeframe pair                           |
//+------------------------------------------------------------------+
int GetSymbolSignal(string sym, int tf) {
   double close1 = iClose(sym, tf, 0);
   double close2 = iClose(sym, tf, 1);
   double high1  = iHigh(sym, tf, 1);
   double low1   = iLow(sym, tf, 1);
   
   if (close1 == 0 || close2 == 0) return 0;
   
   double ma, atrVal, upper, lower;
   
   if (IsHMA()) {
      // For HMA on other symbols, use iCustom approach - simplified: use EMA
      ma = iMA(sym, tf, Inp_MA_Period, 0, MODE_EMA, PRICE_CLOSE, 0);
   } else {
      int method = MATypeToMethod(Inp_MA_Type);
      ma = iMA(sym, tf, Inp_MA_Period, 0, method, PRICE_CLOSE, 0);
   }
   
   atrVal = iATR(sym, tf, Inp_ATR_Period, 0);
   
   if (Inp_Smooth_Period > 1) {
      // Smooth ATR with SMA
      double sum = 0;
      for (int i = 0; i < Inp_Smooth_Period; i++) {
         sum += iATR(sym, tf, Inp_ATR_Period, i);
      }
      atrVal = sum / Inp_Smooth_Period;
   }
   
   upper = ma + atrVal * Inp_ATR_Multiplier;
   lower = ma - atrVal * Inp_ATR_Multiplier;
   
   double prevUpper = upper; // Since MA and ATR don't change much between bars, approximate
   double prevLower = lower;
   
   // For previous bar values, fetch them
   double prevMA, prevATR;
   if (IsHMA()) {
      prevMA = iMA(sym, tf, Inp_MA_Period, 0, MODE_EMA, PRICE_CLOSE, 1);
   } else {
      int method = MATypeToMethod(Inp_MA_Type);
      prevMA = iMA(sym, tf, Inp_MA_Period, 0, method, PRICE_CLOSE, 1);
   }
   prevATR = iATR(sym, tf, Inp_ATR_Period, 1);
   if (Inp_Smooth_Period > 1) {
      double sum = 0;
      for (int i = 0; i < Inp_Smooth_Period; i++) {
         sum += iATR(sym, tf, Inp_ATR_Period, 1 + i);
      }
      prevATR = sum / Inp_Smooth_Period;
   }
   prevUpper = prevMA + prevATR * Inp_ATR_Multiplier;
   prevLower = prevMA - prevATR * Inp_ATR_Multiplier;
   
   if (high1 > prevUpper && close1 < upper) return 1;
   if (low1 < prevLower && close1 > lower) return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Initialize symbol arrays                                        |
//+------------------------------------------------------------------+
void InitSymbols() {
   string symInputs[20] = {Inp_S1_Sym, Inp_S2_Sym, Inp_S3_Sym, Inp_S4_Sym, Inp_S5_Sym,
                           Inp_S6_Sym, Inp_S7_Sym, Inp_S8_Sym, Inp_S9_Sym, Inp_S10_Sym};
   string tfInputs[20]  = {Inp_S1_TF, Inp_S2_TF, Inp_S3_TF, Inp_S4_TF, Inp_S5_TF,
                           Inp_S6_TF, Inp_S7_TF, Inp_S8_TF, Inp_S9_TF, Inp_S10_TF};
   
   int n = MathMin(Inp_Num_Symbols, 20);
   ArrayResize(gSymbols, n);
   ArrayResize(gTimeframes, n);
   ArrayResize(gTFStr, n);
   
   for (int i = 0; i < n; i++) {
      gSymbols[i] = symInputs[i];
      gTFStr[i] = tfInputs[i];
      gTimeframes[i] = StrToTF(tfInputs[i]);
   }
}

//+------------------------------------------------------------------+ 
//| Draw signal label on chart                                       |
//+------------------------------------------------------------------+
void DrawSignal(bool isBuy, int barShift, double price) {
   string name = "ICT_SIG_" + (isBuy ? "BUY_" : "SELL_") + IntegerToString(barShift);
   datetime t = iTime(_Symbol, _Period, barShift);
   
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
   datetime oldest = iTime(_Symbol, _Period, keepBars);
   for (int i = ObjectsTotal(0); i >= 0; i--) {
      string nm = ObjectName(0, i);
      if (StringSubstr(nm, 0, 8) == "ICT_SIG_") {
         datetime ot = (datetime)ObjectGetInteger(0, nm, OBJPROP_TIME);
         if (ot < oldest) {
            ObjectDelete(0, nm);
         }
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
   
   IndicatorShortName("ICT AI ATR Screener");
   
   gObjectsCreated = false;
   gLastBuyTime = 0;
   gLastSellTime = 0;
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
      if (StringSubstr(nm, 0, 8) == "ICT_SIG_" || StringSubstr(nm, 0, 8) == "ICT_TBL_") {
         ObjectDelete(0, nm);
      }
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
   
   int start = prev_calculated > 1 ? prev_calculated - 2 : 2;
   if (start < 2) start = 2;
   if (start >= rates_total) start = rates_total - 1;
   
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   
   //--- Calculate ATR (RMA of True Range)
   double tr[], atrRaw[];
   ArrayResize(tr, rates_total);
   ArrayResize(atrRaw, rates_total);
   
   for (int i = rates_total - 1; i >= 0; i--) {
      if (i >= rates_total - 1) { tr[i] = 0; continue; }
      int idx = rates_total - 1 - i;
      double h = high[idx];
      double l = low[idx];
      double pc = close[idx + 1];
      tr[idx] = MathMax(h - l, MathMax(MathAbs(h - pc), MathAbs(l - pc)));
   }
   
   // ATR (RMA of TR) from oldest to newest
   if (rates_total > Inp_ATR_Period) {
      double sumTr = 0;
      for (int i = 0; i < Inp_ATR_Period; i++) sumTr += tr[i];
      atrRaw[Inp_ATR_Period - 1] = sumTr / Inp_ATR_Period;
      for (int i = Inp_ATR_Period; i < rates_total; i++) {
         atrRaw[i] = (atrRaw[i - 1] * (Inp_ATR_Period - 1) + tr[i]) / Inp_ATR_Period;
      }
   }
   
   // Smooth ATR if needed
   double atrSmooth[];
   ArrayResize(atrSmooth, rates_total);
   if (Inp_Smooth_Period > 1) {
      for (int i = 0; i < rates_total; i++) {
         if (i < Inp_Smooth_Period - 1) {
            atrSmooth[i] = atrRaw[i];
            continue;
         }
         double s = 0;
         for (int j = 0; j < Inp_Smooth_Period; j++) s += atrRaw[i - j];
         atrSmooth[i] = s / Inp_Smooth_Period;
      }
   } else {
      for (int i = 0; i < rates_total; i++) atrSmooth[i] = atrRaw[i];
   }
   
   //--- Calculate Moving Average
   if (IsHMA()) {
      // HMA: two-pass WMA
      int half = Inp_MA_Period / 2;
      int sqrtP = (int)MathSqrt(Inp_MA_Period);
      if (sqrtP < 1) sqrtP = 1;
      
      double wmaHalf[], wmaFull[], diff[];
      ArrayResize(wmaHalf, rates_total);
      ArrayResize(wmaFull, rates_total);
      ArrayResize(diff, rates_total);
      
      for (int i = 0; i < rates_total - Inp_MA_Period; i++) {
         wmaHalf[i] = WMA(close, half, i);
         wmaFull[i] = WMA(close, Inp_MA_Period, i);
         diff[i] = 2 * wmaHalf[i] - wmaFull[i];
      }
      for (int i = 0; i < rates_total - sqrtP; i++) {
         ExtMABuffer[i] = WMA(diff, sqrtP, i);
      }
      for (int i = rates_total - sqrtP; i < rates_total; i++) {
         ExtMABuffer[i] = close[i];
      }
   } else {
      int method = MATypeToMethod(Inp_MA_Type);
      for (int i = start; i < rates_total; i++) {
         int idx = rates_total - 1 - i;
         ExtMABuffer[idx] = iMA(_Symbol, _Period, Inp_MA_Period, 0, method, PRICE_CLOSE, idx);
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
      double maVal = ExtMABuffer[i];
      double atrVal = atrSmooth[i];
      ExtUpperBuffer[i] = maVal + atrVal * Inp_ATR_Multiplier;
      ExtLowerBuffer[i] = maVal - atrVal * Inp_ATR_Multiplier;
      ExtFillUpperBuffer[i] = ExtUpperBuffer[i];
      ExtFillLowerBuffer[i] = ExtLowerBuffer[i];
   }
   
   //--- Check for signals on bar 0/1
   int currBar = rates_total - 1;
   if (currBar - gLastSignalBar >= Inp_Signal_Gap) {
      int idx1 = 1; // previous bar
      int idx0 = 0; // current bar
      
      if (idx1 < rates_total && idx0 < rates_total) {
         double prevHigh = high[idx1];
         double prevLow = low[idx1];
         double currClose = close[idx0];
         double prevUpper = ExtUpperBuffer[idx1];
         double prevLower = ExtLowerBuffer[idx1];
         double currUpper = ExtUpperBuffer[idx0];
         double currLower = ExtLowerBuffer[idx0];
         
         if (prevHigh > prevUpper && currClose < currUpper) {
            // BUY signal
            gLastSignalBar = currBar;
            DrawSignal(true, 0, low[idx0] - 5 * _Point);
            if (Inp_Alert_Enabled) {
               Alert("ICT AI ATR BUY: ", _Symbol, " @ ", close[idx0]);
            }
         } else if (prevLow < prevLower && currClose > currLower) {
            // SELL signal
            gLastSignalBar = currBar;
            DrawSignal(false, 0, high[idx0] + 5 * _Point);
            if (Inp_Alert_Enabled) {
               Alert("ICT AI ATR SELL: ", _Symbol, " @ ", close[idx0]);
            }
         }
      }
   }
   
   //--- Update multi-symbol table
   int sigArr[20];
   for (int i = 0; i < Inp_Num_Symbols; i++) {
      sigArr[i] = GetSymbolSignal(gSymbols[i], gTimeframes[i]);
   }
   DrawTable(sigArr);
   
   //--- Clean old signal labels
   CleanSignals(100);
   
   return rates_total;
}
//+------------------------------------------------------------------+
