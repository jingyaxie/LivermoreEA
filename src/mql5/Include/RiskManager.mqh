//+------------------------------------------------------------------+
//|                                                RiskManager.mqh |
//|                                  Copyright 2024, Trading System |
//|                                             https://trading.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading System"
#property link      "https://trading.com"
#property version   "1.00"
#property description "风险控制管理器"

//+------------------------------------------------------------------+
//| 风控管理器类                                                       |
//+------------------------------------------------------------------+
class CRiskManager
{
private:
    bool m_initialized;
    
    // 风险参数
    double m_maxRiskPerTrade;
    double m_maxDailyRisk;
    double m_maxDrawdown;
    double m_minRiskReward;
    int m_maxHoldingTime;
    
    // 账户状态
    double m_initialBalance;
    double m_currentBalance;
    double m_peakBalance;
    double m_currentDrawdown;
    double m_dailyPnL;
    
    // 交易统计
    int m_dailyTradeCount;
    int m_consecutiveLosses;
    datetime m_lastTradeTime;
    
    // 持仓管理
    double m_totalExposure;
    int m_totalPositions;
    
public:
    // 构造函数
    CRiskManager()
    {
        m_initialized = false;
        m_maxRiskPerTrade = 0.01;
        m_maxDailyRisk = 0.02;
        m_maxDrawdown = 0.05;
        m_minRiskReward = 2.0;
        m_maxHoldingTime = 48;
        
        m_initialBalance = 0.0;
        m_currentBalance = 0.0;
        m_peakBalance = 0.0;
        m_currentDrawdown = 0.0;
        m_dailyPnL = 0.0;
        
        m_dailyTradeCount = 0;
        m_consecutiveLosses = 0;
        m_lastTradeTime = 0;
        
        m_totalExposure = 0.0;
        m_totalPositions = 0;
    }
    
    // 析构函数
    ~CRiskManager()
    {
        // 清理资源
    }
    
    // 初始化
    bool Initialize(double maxRiskPerTrade, double maxDailyRisk, double maxDrawdown)
    {
        m_maxRiskPerTrade = maxRiskPerTrade;
        m_maxDailyRisk = maxDailyRisk;
        m_maxDrawdown = maxDrawdown;
        
        // 获取账户信息
        m_initialBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        m_currentBalance = m_initialBalance;
        m_peakBalance = m_initialBalance;
        
        m_initialized = true;
        return true;
    }
    
    // 检查风险限制
    bool CheckRiskLimits()
    {
        if(!m_initialized) return false;
        
        // 更新账户状态
        UpdateAccountStatus();
        
        // 检查回撤限制
        if(m_currentDrawdown > m_maxDrawdown)
        {
            Print("达到最大回撤限制: ", DoubleToString(m_currentDrawdown * 100, 2), "%");
            return false;
        }
        
        // 检查每日风险限制
        if(m_dailyPnL < -(m_initialBalance * m_maxDailyRisk))
        {
            Print("达到每日最大风险限制: ", DoubleToString(m_dailyPnL, 2));
            return false;
        }
        
        // 检查连续亏损
        if(m_consecutiveLosses >= 5)
        {
            Print("连续亏损次数过多: ", m_consecutiveLosses);
            return false;
        }
        
        // 检查持仓时间
        if(!CheckHoldingTime())
        {
            Print("持仓时间过长");
            return false;
        }
        
        return true;
    }
    
    // 计算仓位大小
    double CalculatePositionSize()
    {
        if(!m_initialized) return 0.0;
        
        // 获取当前账户余额
        double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        
        // 计算风险金额
        double riskAmount = currentBalance * m_maxRiskPerTrade;
        
        // 获取当前价格和ATR
        double currentPrice = SymbolInfoDouble(Symbol(), SYMBOL_ASK);
        double atr = GetATR();
        
        if(atr <= 0) return 0.0;
        
        // 计算止损距离（以ATR为单位）
        double stopLossDistance = atr * 2.0; // 2倍ATR作为止损
        
        // 计算仓位大小
        double positionSize = riskAmount / stopLossDistance;
        
        // 获取最小和最大仓位限制
        double minVolume = SymbolInfoDouble(Symbol(), SYMBOL_VOLUME_MIN);
        double maxVolume = SymbolInfoDouble(Symbol(), SYMBOL_VOLUME_MAX);
        double volumeStep = SymbolInfoDouble(Symbol(), SYMBOL_VOLUME_STEP);
        
        // 规范化仓位大小
        positionSize = MathMax(positionSize, minVolume);
        positionSize = MathMin(positionSize, maxVolume);
        positionSize = NormalizeDouble(positionSize / volumeStep, 0) * volumeStep;
        
        return positionSize;
    }
    
    // 计算动态止损
    double CalculateDynamicStopLoss(ENUM_ORDER_TYPE orderType, double entryPrice)
    {
        double atr = GetATR();
        double stopLoss = 0.0;
        
        if(orderType == ORDER_TYPE_BUY)
        {
            stopLoss = entryPrice - (atr * 2.0);
        }
        else if(orderType == ORDER_TYPE_SELL)
        {
            stopLoss = entryPrice + (atr * 2.0);
        }
        
        // 规范化价格
        double tickSize = SymbolInfoDouble(Symbol(), SYMBOL_TRADE_TICK_SIZE);
        stopLoss = NormalizeDouble(stopLoss / tickSize, 0) * tickSize;
        
        return stopLoss;
    }
    
    // 计算动态止盈
    double CalculateDynamicTakeProfit(ENUM_ORDER_TYPE orderType, double entryPrice, double stopLoss)
    {
        double riskDistance = MathAbs(entryPrice - stopLoss);
        double takeProfit = 0.0;
        
        if(orderType == ORDER_TYPE_BUY)
        {
            takeProfit = entryPrice + (riskDistance * m_minRiskReward);
        }
        else if(orderType == ORDER_TYPE_SELL)
        {
            takeProfit = entryPrice - (riskDistance * m_minRiskReward);
        }
        
        // 规范化价格
        double tickSize = SymbolInfoDouble(Symbol(), SYMBOL_TRADE_TICK_SIZE);
        takeProfit = NormalizeDouble(takeProfit / tickSize, 0) * tickSize;
        
        return takeProfit;
    }
    
    // 检查风险收益比
    bool CheckRiskRewardRatio(double entryPrice, double stopLoss, double takeProfit)
    {
        double riskDistance = MathAbs(entryPrice - stopLoss);
        double rewardDistance = MathAbs(takeProfit - entryPrice);
        
        if(riskDistance <= 0) return false;
        
        double riskRewardRatio = rewardDistance / riskDistance;
        
        return riskRewardRatio >= m_minRiskReward;
    }
    
    // 更新交易统计
    void UpdateTradeStatistics(bool isWin, double profit)
    {
        if(isWin)
        {
            m_consecutiveLosses = 0;
        }
        else
        {
            m_consecutiveLosses++;
        }
        
        m_dailyPnL += profit;
        m_dailyTradeCount++;
        m_lastTradeTime = TimeCurrent();
    }
    
    // 检查持仓时间
    bool CheckHoldingTime()
    {
        datetime currentTime = TimeCurrent();
        
        // 检查是否有持仓超过最大时间
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                datetime openTime = (datetime)PositionGetInteger(POSITION_TIME);
                int holdingHours = (int)((currentTime - openTime) / 3600);
                
                if(holdingHours > m_maxHoldingTime)
                {
                    return false;
                }
            }
        }
        
        return true;
    }
    
    // 获取当前回撤
    double GetCurrentDrawdown()
    {
        return m_currentDrawdown;
    }
    
    // 获取每日盈亏
    double GetDailyPnL()
    {
        return m_dailyPnL;
    }
    
    // 获取连续亏损次数
    int GetConsecutiveLosses()
    {
        return m_consecutiveLosses;
    }
    
    // 重置每日统计
    void ResetDailyStatistics()
    {
        m_dailyPnL = 0.0;
        m_dailyTradeCount = 0;
    }
    
    // 检查市场条件
    bool CheckMarketConditions()
    {
        // 检查点差
        double spread = SymbolInfoInteger(Symbol(), SYMBOL_SPREAD);
        if(spread > 50) // 点差过大
        {
            return false;
        }
        
        // 检查波动率
        double atr = GetATR();
        double avgATR = GetAverageATR(20);
        
        if(atr < avgATR * 0.5 || atr > avgATR * 3.0) // 波动率异常
        {
            return false;
        }
        
        // 检查交易时间
        if(!IsTradingTime())
        {
            return false;
        }
        
        return true;
    }
    
    // 计算相关性风险
    double CalculateCorrelationRisk()
    {
        // 这里可以实现相关性计算逻辑
        // 简化版本返回0
        return 0.0;
    }
    
    // 检查紧急停止条件
    bool CheckEmergencyStop()
    {
        // 检查回撤是否超过紧急停止阈值
        if(m_currentDrawdown > m_maxDrawdown * 0.8)
        {
            Print("触发紧急停止：回撤接近限制");
            return true;
        }
        
        // 检查连续亏损
        if(m_consecutiveLosses >= 3)
        {
            Print("触发紧急停止：连续亏损过多");
            return true;
        }
        
        return false;
    }
    
private:
    // 更新账户状态
    void UpdateAccountStatus()
    {
        m_currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        
        // 更新峰值余额
        if(m_currentBalance > m_peakBalance)
        {
            m_peakBalance = m_currentBalance;
        }
        
        // 计算当前回撤
        if(m_peakBalance > 0)
        {
            m_currentDrawdown = (m_peakBalance - m_currentBalance) / m_peakBalance;
        }
        
        // 更新持仓信息
        UpdatePositionInfo();
    }
    
    // 更新持仓信息
    void UpdatePositionInfo()
    {
        m_totalPositions = PositionsTotal();
        m_totalExposure = 0.0;
        
        for(int i = 0; i < m_totalPositions; i++)
        {
            if(PositionSelectByIndex(i))
            {
                double volume = PositionGetDouble(POSITION_VOLUME);
                double price = PositionGetDouble(POSITION_PRICE_CURRENT);
                m_totalExposure += volume * price;
            }
        }
    }
    
    // 获取ATR值
    double GetATR()
    {
        double atr[];
        ArraySetAsSeries(atr, true);
        
        int atrHandle = iATR(Symbol(), Period(), 14);
        if(atrHandle == INVALID_HANDLE) return 0.0;
        
        if(CopyBuffer(atrHandle, 0, 0, 1, atr) <= 0)
        {
            IndicatorRelease(atrHandle);
            return 0.0;
        }
        
        IndicatorRelease(atrHandle);
        return atr[0];
    }
    
    // 获取平均ATR
    double GetAverageATR(int period)
    {
        double atr[];
        ArraySetAsSeries(atr, true);
        
        int atrHandle = iATR(Symbol(), Period(), 14);
        if(atrHandle == INVALID_HANDLE) return 0.0;
        
        if(CopyBuffer(atrHandle, 0, 0, period, atr) <= 0)
        {
            IndicatorRelease(atrHandle);
            return 0.0;
        }
        
        double sum = 0.0;
        for(int i = 0; i < period; i++)
        {
            sum += atr[i];
        }
        
        IndicatorRelease(atrHandle);
        return sum / period;
    }
    
    // 检查交易时间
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
    
    // 计算凯利公式仓位
    double CalculateKellyPosition(double winRate, double avgWin, double avgLoss)
    {
        if(avgLoss <= 0) return 0.0;
        
        double kellyFraction = (winRate * avgWin - (1 - winRate) * avgLoss) / avgWin;
        
        // 使用凯利公式的25%作为保守估计
        return MathMax(0.0, kellyFraction * 0.25);
    }
    
    // 计算波动率调整仓位
    double CalculateVolatilityAdjustedPosition(double basePosition)
    {
        double currentATR = GetATR();
        double avgATR = GetAverageATR(20);
        
        if(avgATR <= 0) return basePosition;
        
        double volatilityRatio = currentATR / avgATR;
        
        // 高波动率时减少仓位，低波动率时增加仓位
        if(volatilityRatio > 1.5)
        {
            return basePosition * 0.7;
        }
        else if(volatilityRatio < 0.7)
        {
            return basePosition * 1.2;
        }
        
        return basePosition;
    }
};
