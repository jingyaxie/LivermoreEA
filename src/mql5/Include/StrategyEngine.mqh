//+------------------------------------------------------------------+
//|                                              StrategyEngine.mqh |
//|                                  Copyright 2024, Trading System |
//|                                             https://trading.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading System"
#property link      "https://trading.com"
#property version   "1.00"
#property description "利弗莫尔价格行为策略引擎"

//+------------------------------------------------------------------+
//| 策略引擎类                                                         |
//+------------------------------------------------------------------+
class CStrategyEngine
{
private:
    string m_symbol;
    ENUM_TIMEFRAMES m_timeframe;
    bool m_initialized;
    
    // 利弗莫尔策略参数
    int m_supportResistancePeriod;
    double m_breakoutThreshold;
    double m_trendStrengthThreshold;
    double m_reversalConfidence;
    bool m_volumeConfirmation;
    
    // 市场数据结构
    struct MarketData
    {
        double high[];
        double low[];
        double close[];
        double volume[];
        datetime time[];
        double atr[];
        double rsi[];
        double maFast[];
        double maSlow[];
    };
    
    MarketData m_data;
    
public:
    // 构造函数
    CStrategyEngine()
    {
        m_initialized = false;
        m_supportResistancePeriod = 20;
        m_breakoutThreshold = 0.001;
        m_trendStrengthThreshold = 0.6;
        m_reversalConfidence = 0.7;
        m_volumeConfirmation = true;
    }
    
    // 析构函数
    ~CStrategyEngine()
    {
        // 清理资源
    }
    
    // 初始化
    bool Initialize(string symbol, ENUM_TIMEFRAMES timeframe)
    {
        m_symbol = symbol;
        m_timeframe = timeframe;
        
        // 初始化数组
        ArraySetAsSeries(m_data.high, true);
        ArraySetAsSeries(m_data.low, true);
        ArraySetAsSeries(m_data.close, true);
        ArraySetAsSeries(m_data.volume, true);
        ArraySetAsSeries(m_data.time, true);
        ArraySetAsSeries(m_data.atr, true);
        ArraySetAsSeries(m_data.rsi, true);
        ArraySetAsSeries(m_data.maFast, true);
        ArraySetAsSeries(m_data.maSlow, true);
        
        m_initialized = true;
        return true;
    }
    
    // 更新市场数据
    bool UpdateMarketData()
    {
        if(!m_initialized) return false;
        
        // 获取价格数据
        if(CopyHigh(m_symbol, m_timeframe, 0, 100, m_data.high) <= 0 ||
           CopyLow(m_symbol, m_timeframe, 0, 100, m_data.low) <= 0 ||
           CopyClose(m_symbol, m_timeframe, 0, 100, m_data.close) <= 0 ||
           CopyTickVolume(m_symbol, m_timeframe, 0, 100, m_data.volume) <= 0 ||
           CopyTime(m_symbol, m_timeframe, 0, 100, m_data.time) <= 0)
        {
            return false;
        }
        
        // 获取技术指标数据
        int atrHandle = iATR(m_symbol, m_timeframe, 14);
        int rsiHandle = iRSI(m_symbol, m_timeframe, 14, PRICE_CLOSE);
        int maFastHandle = iMA(m_symbol, m_timeframe, 10, 0, MODE_SMA, PRICE_CLOSE);
        int maSlowHandle = iMA(m_symbol, m_timeframe, 20, 0, MODE_SMA, PRICE_CLOSE);
        
        if(atrHandle == INVALID_HANDLE || rsiHandle == INVALID_HANDLE || 
           maFastHandle == INVALID_HANDLE || maSlowHandle == INVALID_HANDLE)
        {
            return false;
        }
        
        if(CopyBuffer(atrHandle, 0, 0, 100, m_data.atr) <= 0 ||
           CopyBuffer(rsiHandle, 0, 0, 100, m_data.rsi) <= 0 ||
           CopyBuffer(maFastHandle, 0, 0, 100, m_data.maFast) <= 0 ||
           CopyBuffer(maSlowHandle, 0, 0, 100, m_data.maSlow) <= 0)
        {
            return false;
        }
        
        // 释放句柄
        IndicatorRelease(atrHandle);
        IndicatorRelease(rsiHandle);
        IndicatorRelease(maFastHandle);
        IndicatorRelease(maSlowHandle);
        
        return true;
    }
    
    // 识别关键价位
    bool IdentifyKeyLevels(double &support, double &resistance)
    {
        if(!m_initialized) return false;
        
        // 计算支撑位
        support = CalculateSupportLevel();
        
        // 计算阻力位
        resistance = CalculateResistanceLevel();
        
        return true;
    }
    
    // 识别价格行为模式
    ENUM_PATTERN_TYPE IdentifyPattern()
    {
        if(!m_initialized) return PATTERN_NONE;
        
        // 检查箱体模式
        if(IsBoxPattern()) return PATTERN_BOX;
        
        // 检查趋势模式
        if(IsTrendPattern()) return PATTERN_TREND;
        
        // 检查反转模式
        if(IsReversalPattern()) return PATTERN_REVERSAL;
        
        return PATTERN_NONE;
    }
    
    // 计算趋势强度
    double CalculateTrendStrength()
    {
        if(!m_initialized) return 0.0;
        
        double trendStrength = 0.0;
        
        // 基于移动平均线计算趋势强度
        if(m_data.maFast[0] > m_data.maSlow[0])
        {
            trendStrength = (m_data.maFast[0] - m_data.maSlow[0]) / m_data.maSlow[0];
        }
        else
        {
            trendStrength = -(m_data.maSlow[0] - m_data.maFast[0]) / m_data.maFast[0];
        }
        
        // 基于RSI调整趋势强度
        double rsiFactor = 1.0;
        if(m_data.rsi[0] > 50)
        {
            rsiFactor = m_data.rsi[0] / 100.0;
        }
        else
        {
            rsiFactor = (100.0 - m_data.rsi[0]) / 100.0;
        }
        
        return MathAbs(trendStrength) * rsiFactor;
    }
    
    // 检测突破信号
    ENUM_BREAKOUT_TYPE DetectBreakout()
    {
        if(!m_initialized) return BREAKOUT_NONE;
        
        double support, resistance;
        if(!IdentifyKeyLevels(support, resistance)) return BREAKOUT_NONE;
        
        double currentPrice = m_data.close[0];
        
        // 检查向上突破
        if(currentPrice > resistance + (resistance * m_breakoutThreshold))
        {
            if(m_volumeConfirmation && IsVolumeConfirmed())
            {
                return BREAKOUT_UP;
            }
        }
        
        // 检查向下突破
        if(currentPrice < support - (support * m_breakoutThreshold))
        {
            if(m_volumeConfirmation && IsVolumeConfirmed())
            {
                return BREAKOUT_DOWN;
            }
        }
        
        return BREAKOUT_NONE;
    }
    
    // 检测假突破
    bool IsFakeBreakout()
    {
        if(!m_initialized) return false;
        
        // 检查价格是否快速回到突破区域
        double support, resistance;
        if(!IdentifyKeyLevels(support, resistance)) return false;
        
        double currentPrice = m_data.close[0];
        double previousPrice = m_data.close[1];
        
        // 检查向上假突破
        if(previousPrice > resistance && currentPrice < resistance)
        {
            return true;
        }
        
        // 检查向下假突破
        if(previousPrice < support && currentPrice > support)
        {
            return true;
        }
        
        return false;
    }
    
    // 计算成交量确认
    bool IsVolumeConfirmed()
    {
        if(!m_initialized) return false;
        
        // 计算平均成交量
        double avgVolume = 0.0;
        for(int i = 1; i <= 20; i++)
        {
            avgVolume += m_data.volume[i];
        }
        avgVolume /= 20.0;
        
        // 检查当前成交量是否大于平均成交量
        return m_data.volume[0] > avgVolume * 1.2;
    }
    
    // 获取市场状态
    ENUM_MARKET_STATE GetMarketState()
    {
        if(!m_initialized) return MARKET_UNKNOWN;
        
        double trendStrength = CalculateTrendStrength();
        
        if(trendStrength > m_trendStrengthThreshold)
        {
            return MARKET_TRENDING;
        }
        else if(trendStrength < 0.2)
        {
            return MARKET_RANGING;
        }
        else
        {
            return MARKET_MIXED;
        }
    }
    
private:
    // 计算支撑位
    double CalculateSupportLevel()
    {
        double minLow = m_data.low[0];
        
        for(int i = 1; i < m_supportResistancePeriod; i++)
        {
            if(m_data.low[i] < minLow)
            {
                minLow = m_data.low[i];
            }
        }
        
        return minLow;
    }
    
    // 计算阻力位
    double CalculateResistanceLevel()
    {
        double maxHigh = m_data.high[0];
        
        for(int i = 1; i < m_supportResistancePeriod; i++)
        {
            if(m_data.high[i] > maxHigh)
            {
                maxHigh = m_data.high[i];
            }
        }
        
        return maxHigh;
    }
    
    // 检查箱体模式
    bool IsBoxPattern()
    {
        double support, resistance;
        if(!IdentifyKeyLevels(support, resistance)) return false;
        
        double range = resistance - support;
        double avgPrice = (resistance + support) / 2.0;
        
        // 检查价格是否在箱体内震荡
        for(int i = 0; i < 10; i++)
        {
            if(m_data.close[i] < support || m_data.close[i] > resistance)
            {
                return false;
            }
        }
        
        // 检查箱体大小是否合理
        return (range / avgPrice) > 0.005 && (range / avgPrice) < 0.05;
    }
    
    // 检查趋势模式
    bool IsTrendPattern()
    {
        double trendStrength = CalculateTrendStrength();
        return trendStrength > m_trendStrengthThreshold;
    }
    
    // 检查反转模式
    bool IsReversalPattern()
    {
        // 检查RSI超买超卖
        if(m_data.rsi[0] > 70 || m_data.rsi[0] < 30)
        {
            // 检查价格反转
            if(m_data.rsi[0] > 70 && m_data.close[0] < m_data.close[1])
            {
                return true;
            }
            if(m_data.rsi[0] < 30 && m_data.close[0] > m_data.close[1])
            {
                return true;
            }
        }
        
        return false;
    }
};

//+------------------------------------------------------------------+
//| 枚举定义                                                          |
//+------------------------------------------------------------------+
enum ENUM_PATTERN_TYPE
{
    PATTERN_NONE = 0,
    PATTERN_BOX = 1,
    PATTERN_TREND = 2,
    PATTERN_REVERSAL = 3
};

enum ENUM_BREAKOUT_TYPE
{
    BREAKOUT_NONE = 0,
    BREAKOUT_UP = 1,
    BREAKOUT_DOWN = 2
};

enum ENUM_MARKET_STATE
{
    MARKET_UNKNOWN = 0,
    MARKET_TRENDING = 1,
    MARKET_RANGING = 2,
    MARKET_MIXED = 3
};
