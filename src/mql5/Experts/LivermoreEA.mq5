//+------------------------------------------------------------------+
//|                                              LivermoreEA.mq5 |
//|                                  Copyright 2024, Trading System |
//|                                             https://trading.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading System"
#property link      "https://trading.com"
#property version   "1.00"
#property description "基于利弗莫尔价格行为的MT5 EA，集成LLM预测"

// 包含必要的头文件
#include <StrategyEngine.mqh>
#include <RiskManager.mqh>
#include <SignalGenerator.mqh>
#include <OrderManager.mqh>
#include <ParameterManager.mqh>
#include <ReportGenerator.mqh>

//--- 输入参数
input group "=== EA基本设置 ==="
input string   InpSymbol = "XAUUSD";           // 交易品种
input int      InpMagicNumber = 123456;        // 魔术号
input int      InpSlippage = 3;                // 滑点
input int      InpMaxSpread = 50;              // 最大点差

input group "=== 交易设置 ==="
input bool     InpEnableTrading = true;        // 启用交易
input bool     InpEnableBuy = true;            // 允许买入
input bool     InpEnableSell = true;           // 允许卖出
input int      InpMaxPositions = 3;            // 最大持仓数
input int      InpMaxDailyTrades = 10;         // 每日最大交易数

input group "=== 风险控制 ==="
input double   InpMaxRiskPerTrade = 0.01;      // 单笔最大风险(1%)
input double   InpMaxDailyRisk = 0.02;         // 每日最大风险(2%)
input double   InpMaxDrawdown = 0.05;          // 最大回撤(5%)
input double   InpMinRiskReward = 2.0;         // 最小风险收益比
input int      InpMaxHoldingTime = 48;         // 最大持仓时间(小时)

input group "=== 技术指标参数 ==="
input int      InpATRPeriod = 14;              // ATR周期
input double   InpATRMultiplier = 2.0;         // ATR倍数
input int      InpRSIPeriod = 14;              // RSI周期
input int      InpRSIOverbought = 70;          // RSI超买线
input int      InpRSIOversold = 30;            // RSI超卖线
input int      InpMAFast = 10;                 // 快速MA
input int      InpMASlow = 20;                 // 慢速MA

input group "=== 利弗莫尔策略参数 ==="
input int      InpSupportResistancePeriod = 20; // 支撑阻力周期
input double   InpBreakoutThreshold = 0.001;   // 突破阈值
input double   InpTrendStrengthThreshold = 0.6; // 趋势强度阈值
input double   InpReversalConfidence = 0.7;    // 反转置信度
input bool     InpVolumeConfirmation = true;   // 成交量确认

input group "=== LLM集成设置 ==="
input bool     InpEnableLLM = true;            // 启用LLM预测
input string   InpLLMAPIUrl = "http://localhost:8000/api/predict"; // LLM API地址
input string   InpLLMAPIKey = "";              // LLM API密钥
input double   InpLLMWeight = 0.4;             // LLM权重
input int      InpLLMTimeout = 30;             // LLM超时时间

input group "=== 时间周期设置 ==="
input ENUM_TIMEFRAMES InpPrimaryTimeframe = PERIOD_H1; // 主要时间周期
input bool     InpUseMultiTimeframe = true;    // 使用多时间周期
input string   InpSecondaryTimeframes = "M15,M30,H4"; // 次要时间周期

//--- 全局变量
CStrategyEngine* strategyEngine;
CRiskManager* riskManager;
CSignalGenerator* signalGenerator;
COrderManager* orderManager;
CParameterManager* parameterManager;
CReportGenerator* reportGenerator;

// 市场数据
double atr[], rsi[], maFast[], maSlow[];
double high[], low[], close[], volume[];
datetime time[];

// 交易状态
bool isNewBar = false;
datetime lastBarTime = 0;
int dailyTradeCount = 0;
datetime lastTradeDate = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    Print("=== LivermoreEA 初始化开始 ===");
    
    // 初始化数组
    ArraySetAsSeries(atr, true);
    ArraySetAsSeries(rsi, true);
    ArraySetAsSeries(maFast, true);
    ArraySetAsSeries(maSlow, true);
    ArraySetAsSeries(high, true);
    ArraySetAsSeries(low, true);
    ArraySetAsSeries(close, true);
    ArraySetAsSeries(volume, true);
    ArraySetAsSeries(time, true);
    
    // 创建策略引擎
    strategyEngine = new CStrategyEngine();
    if(!strategyEngine.Initialize(InpSymbol, InpPrimaryTimeframe))
    {
        Print("策略引擎初始化失败");
        return INIT_FAILED;
    }
    
    // 创建风控管理器
    riskManager = new CRiskManager();
    if(!riskManager.Initialize(InpMaxRiskPerTrade, InpMaxDailyRisk, InpMaxDrawdown))
    {
        Print("风控管理器初始化失败");
        return INIT_FAILED;
    }
    
    // 创建信号生成器
    signalGenerator = new CSignalGenerator();
    if(!signalGenerator.Initialize(InpATRPeriod, InpRSIPeriod, InpMAFast, InpMASlow))
    {
        Print("信号生成器初始化失败");
        return INIT_FAILED;
    }
    
    // 创建订单管理器
    orderManager = new COrderManager();
    if(!orderManager.Initialize(InpSymbol, InpMagicNumber, InpSlippage))
    {
        Print("订单管理器初始化失败");
        return INIT_FAILED;
    }
    
    // 创建参数管理器
    parameterManager = new CParameterManager();
    if(!parameterManager.Initialize())
    {
        Print("参数管理器初始化失败");
        return INIT_FAILED;
    }
    
    // 创建报告生成器
    reportGenerator = new CReportGenerator();
    if(!reportGenerator.Initialize())
    {
        Print("报告生成器初始化失败");
        return INIT_FAILED;
    }
    
    // 设置LLM集成
    if(InpEnableLLM)
    {
        if(!signalGenerator.SetLLMIntegration(InpLLMAPIUrl, InpLLMAPIKey, InpLLMWeight))
        {
            Print("LLM集成设置失败");
            return INIT_FAILED;
        }
    }
    
    Print("=== LivermoreEA 初始化完成 ===");
    return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    Print("=== LivermoreEA 卸载 ===");
    
    // 清理资源
    if(strategyEngine != NULL) delete strategyEngine;
    if(riskManager != NULL) delete riskManager;
    if(signalGenerator != NULL) delete signalGenerator;
    if(orderManager != NULL) delete orderManager;
    if(parameterManager != NULL) delete parameterManager;
    if(reportGenerator != NULL) delete reportGenerator;
    
    Print("=== LivermoreEA 卸载完成 ===");
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    // 检查是否是新K线
    if(!IsNewBar()) return;
    
    // 检查交易条件
    if(!CheckTradingConditions()) return;
    
    // 更新市场数据
    if(!UpdateMarketData()) return;
    
    // 检查风控
    if(!riskManager.CheckRiskLimits())
    {
        Print("风控检查未通过");
        return;
    }
    
    // 生成交易信号
    ENUM_SIGNAL_TYPE signalType = signalGenerator.GenerateSignal();
    
    // 如果LLM启用，获取LLM预测
    if(InpEnableLLM)
    {
        ENUM_SIGNAL_TYPE llmSignal = signalGenerator.GetLLMPrediction();
        signalType = signalGenerator.FuseSignals(signalType, llmSignal);
    }
    
    // 执行交易
    if(signalType != SIGNAL_NONE)
    {
        ExecuteTrade(signalType);
    }
    
    // 管理现有持仓
    ManagePositions();
    
    // 生成报告
    reportGenerator.UpdateReport();
}

//+------------------------------------------------------------------+
//| 检查是否是新K线                                                   |
//+------------------------------------------------------------------+
bool IsNewBar()
{
    datetime currentBarTime = iTime(InpSymbol, InpPrimaryTimeframe, 0);
    if(currentBarTime != lastBarTime)
    {
        lastBarTime = currentBarTime;
        isNewBar = true;
        return true;
    }
    return false;
}

//+------------------------------------------------------------------+
//| 检查交易条件                                                      |
//+------------------------------------------------------------------+
bool CheckTradingConditions()
{
    // 检查是否启用交易
    if(!InpEnableTrading) return false;
    
    // 检查点差
    double currentSpread = SymbolInfoInteger(InpSymbol, SYMBOL_SPREAD);
    if(currentSpread > InpMaxSpread)
    {
        Print("点差过大: ", currentSpread);
        return false;
    }
    
    // 检查交易时间
    if(!IsTradingTime()) return false;
    
    // 检查每日交易次数
    if(dailyTradeCount >= InpMaxDailyTrades)
    {
        Print("达到每日最大交易次数");
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| 检查交易时间                                                      |
//+------------------------------------------------------------------+
bool IsTradingTime()
{
    datetime currentTime = TimeCurrent();
    MqlDateTime dt;
    TimeToStruct(currentTime, dt);
    
    // 避免周末交易
    if(dt.day_of_week == 0 || dt.day_of_week == 6) return false;
    
    // 检查交易时间（可以根据需要调整）
    int currentHour = dt.hour;
    if(currentHour < 8 || currentHour > 22) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| 更新市场数据                                                      |
//+------------------------------------------------------------------+
bool UpdateMarketData()
{
    // 获取技术指标数据
    int atrHandle = iATR(InpSymbol, InpPrimaryTimeframe, InpATRPeriod);
    int rsiHandle = iRSI(InpSymbol, InpPrimaryTimeframe, InpRSIPeriod, PRICE_CLOSE);
    int maFastHandle = iMA(InpSymbol, InpPrimaryTimeframe, InpMAFast, 0, MODE_SMA, PRICE_CLOSE);
    int maSlowHandle = iMA(InpSymbol, InpPrimaryTimeframe, InpMASlow, 0, MODE_SMA, PRICE_CLOSE);
    
    if(atrHandle == INVALID_HANDLE || rsiHandle == INVALID_HANDLE || 
       maFastHandle == INVALID_HANDLE || maSlowHandle == INVALID_HANDLE)
    {
        Print("技术指标句柄无效");
        return false;
    }
    
    // 复制数据
    if(CopyBuffer(atrHandle, 0, 0, 100, atr) <= 0 ||
       CopyBuffer(rsiHandle, 0, 0, 100, rsi) <= 0 ||
       CopyBuffer(maFastHandle, 0, 0, 100, maFast) <= 0 ||
       CopyBuffer(maSlowHandle, 0, 0, 100, maSlow) <= 0)
    {
        Print("复制技术指标数据失败");
        return false;
    }
    
    // 获取价格数据
    if(CopyHigh(InpSymbol, InpPrimaryTimeframe, 0, 100, high) <= 0 ||
       CopyLow(InpSymbol, InpPrimaryTimeframe, 0, 100, low) <= 0 ||
       CopyClose(InpSymbol, InpPrimaryTimeframe, 0, 100, close) <= 0 ||
       CopyTickVolume(InpSymbol, InpPrimaryTimeframe, 0, 100, volume) <= 0 ||
       CopyTime(InpSymbol, InpPrimaryTimeframe, 0, 100, time) <= 0)
    {
        Print("复制价格数据失败");
        return false;
    }
    
    // 释放句柄
    IndicatorRelease(atrHandle);
    IndicatorRelease(rsiHandle);
    IndicatorRelease(maFastHandle);
    IndicatorRelease(maSlowHandle);
    
    return true;
}

//+------------------------------------------------------------------+
//| 执行交易                                                          |
//+------------------------------------------------------------------+
void ExecuteTrade(ENUM_SIGNAL_TYPE signalType)
{
    // 计算仓位大小
    double positionSize = riskManager.CalculatePositionSize();
    
    // 计算止损止盈
    double stopLoss = 0, takeProfit = 0;
    if(!CalculateStopLossTakeProfit(signalType, stopLoss, takeProfit))
    {
        Print("计算止损止盈失败");
        return;
    }
    
    // 执行订单
    bool orderResult = false;
    if(signalType == SIGNAL_BUY && InpEnableBuy)
    {
        orderResult = orderManager.OpenBuy(positionSize, stopLoss, takeProfit);
    }
    else if(signalType == SIGNAL_SELL && InpEnableSell)
    {
        orderResult = orderManager.OpenSell(positionSize, stopLoss, takeProfit);
    }
    
    if(orderResult)
    {
        dailyTradeCount++;
        Print("交易执行成功: ", EnumToString(signalType));
    }
    else
    {
        Print("交易执行失败: ", EnumToString(signalType));
    }
}

//+------------------------------------------------------------------+
//| 计算止损止盈                                                      |
//+------------------------------------------------------------------+
bool CalculateStopLossTakeProfit(ENUM_SIGNAL_TYPE signalType, double &stopLoss, double &takeProfit)
{
    double currentPrice = SymbolInfoDouble(InpSymbol, SYMBOL_ASK);
    double atrValue = atr[0];
    
    if(signalType == SIGNAL_BUY)
    {
        stopLoss = currentPrice - (atrValue * InpATRMultiplier);
        takeProfit = currentPrice + (atrValue * InpATRMultiplier * InpMinRiskReward);
    }
    else if(signalType == SIGNAL_SELL)
    {
        stopLoss = currentPrice + (atrValue * InpATRMultiplier);
        takeProfit = currentPrice - (atrValue * InpATRMultiplier * InpMinRiskReward);
    }
    else
    {
        return false;
    }
    
    // 规范化价格
    double tickSize = SymbolInfoDouble(InpSymbol, SYMBOL_TRADE_TICK_SIZE);
    stopLoss = NormalizeDouble(stopLoss / tickSize, 0) * tickSize;
    takeProfit = NormalizeDouble(takeProfit / tickSize, 0) * tickSize;
    
    return true;
}

//+------------------------------------------------------------------+
//| 管理持仓                                                          |
//+------------------------------------------------------------------+
void ManagePositions()
{
    // 检查持仓时间
    orderManager.CheckHoldingTime(InpMaxHoldingTime);
    
    // 更新追踪止损
    if(InpATRMultiplier > 0)
    {
        orderManager.UpdateTrailingStop(atr[0] * InpATRMultiplier);
    }
    
    // 检查部分平仓条件
    orderManager.CheckPartialClose();
}

//+------------------------------------------------------------------+
//| 枚举定义                                                          |
//+------------------------------------------------------------------+
enum ENUM_SIGNAL_TYPE
{
    SIGNAL_NONE = 0,
    SIGNAL_BUY = 1,
    SIGNAL_SELL = 2
};

//+------------------------------------------------------------------+
//| 枚举转字符串                                                      |
//+------------------------------------------------------------------+
string EnumToString(ENUM_SIGNAL_TYPE signalType)
{
    switch(signalType)
    {
        case SIGNAL_NONE: return "NONE";
        case SIGNAL_BUY: return "BUY";
        case SIGNAL_SELL: return "SELL";
        default: return "UNKNOWN";
    }
}
