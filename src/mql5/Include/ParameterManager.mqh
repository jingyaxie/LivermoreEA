//+------------------------------------------------------------------+
//|                                            ParameterManager.mqh |
//|                                  Copyright 2024, Trading System |
//|                                             https://trading.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading System"
#property link      "https://trading.com"
#property version   "1.00"
#property description "参数管理器"

//+------------------------------------------------------------------+
//| 时间周期参数结构                                                    |
//+------------------------------------------------------------------+
struct TimeframeParams
{
    ENUM_TIMEFRAMES timeframe;
    double atr_multiplier;
    double risk_reward_ratio;
    int max_holding_time;
    double signal_threshold;
    double llm_weight;
    double volume_threshold;
    double breakout_threshold;
    double trend_strength_threshold;
    int max_positions;
    double stop_loss_atr;
    double take_profit_atr;
};

//+------------------------------------------------------------------+
//| 参数管理器类                                                       |
//+------------------------------------------------------------------+
class CParameterManager
{
private:
    bool m_initialized;
    
    // 时间周期参数数组
    TimeframeParams m_timeframeParams[];
    
    // 当前时间周期
    ENUM_TIMEFRAMES m_currentTimeframe;
    
    // 自适应参数
    double m_volatilityAdjustment;
    double m_marketConditionAdjustment;
    
public:
    // 构造函数
    CParameterManager()
    {
        m_initialized = false;
        m_currentTimeframe = PERIOD_H1;
        m_volatilityAdjustment = 1.0;
        m_marketConditionAdjustment = 1.0;
    }
    
    // 析构函数
    ~CParameterManager()
    {
        // 清理资源
    }
    
    // 初始化
    bool Initialize()
    {
        // 初始化默认参数
        InitializeDefaultParameters();
        
        // 加载配置文件
        LoadConfiguration();
        
        m_initialized = true;
        return true;
    }
    
    // 获取当前时间周期参数
    TimeframeParams GetCurrentTimeframeParams()
    {
        for(int i = 0; i < ArraySize(m_timeframeParams); i++)
        {
            if(m_timeframeParams[i].timeframe == m_currentTimeframe)
            {
                return m_timeframeParams[i];
            }
        }
        
        // 如果没找到，返回默认参数
        return GetDefaultParams();
    }
    
    // 设置当前时间周期
    void SetCurrentTimeframe(ENUM_TIMEFRAMES timeframe)
    {
        m_currentTimeframe = timeframe;
    }
    
    // 获取自适应参数
    double GetVolatilityAdjustment()
    {
        return m_volatilityAdjustment;
    }
    
    double GetMarketConditionAdjustment()
    {
        return m_marketConditionAdjustment;
    }
    
    // 更新自适应参数
    void UpdateAdaptiveParameters()
    {
        UpdateVolatilityAdjustment();
        UpdateMarketConditionAdjustment();
    }
    
    // 获取调整后的参数
    TimeframeParams GetAdjustedParams()
    {
        TimeframeParams params = GetCurrentTimeframeParams();
        
        // 应用波动率调整
        params.atr_multiplier *= m_volatilityAdjustment;
        params.risk_reward_ratio *= m_volatilityAdjustment;
        params.signal_threshold /= m_volatilityAdjustment;
        
        // 应用市场条件调整
        params.llm_weight *= m_marketConditionAdjustment;
        params.trend_strength_threshold /= m_marketConditionAdjustment;
        params.max_holding_time = (int)(params.max_holding_time * m_marketConditionAdjustment);
        
        return params;
    }
    
private:
    // 初始化默认参数
    void InitializeDefaultParameters()
    {
        ArrayResize(m_timeframeParams, 7);
        
        // M1参数
        m_timeframeParams[0].timeframe = PERIOD_M1;
        m_timeframeParams[0].atr_multiplier = 1.5;
        m_timeframeParams[0].risk_reward_ratio = 1.5;
        m_timeframeParams[0].max_holding_time = 2;
        m_timeframeParams[0].signal_threshold = 0.7;
        m_timeframeParams[0].llm_weight = 0.3;
        m_timeframeParams[0].volume_threshold = 1.2;
        m_timeframeParams[0].breakout_threshold = 0.0005;
        m_timeframeParams[0].trend_strength_threshold = 0.5;
        m_timeframeParams[0].max_positions = 2;
        m_timeframeParams[0].stop_loss_atr = 1.0;
        m_timeframeParams[0].take_profit_atr = 2.0;
        
        // M5参数
        m_timeframeParams[1].timeframe = PERIOD_M5;
        m_timeframeParams[1].atr_multiplier = 1.8;
        m_timeframeParams[1].risk_reward_ratio = 1.8;
        m_timeframeParams[1].max_holding_time = 4;
        m_timeframeParams[1].signal_threshold = 0.65;
        m_timeframeParams[1].llm_weight = 0.35;
        m_timeframeParams[1].volume_threshold = 1.1;
        m_timeframeParams[1].breakout_threshold = 0.0008;
        m_timeframeParams[1].trend_strength_threshold = 0.55;
        m_timeframeParams[1].max_positions = 2;
        m_timeframeParams[1].stop_loss_atr = 1.2;
        m_timeframeParams[1].take_profit_atr = 2.2;
        
        // M15参数
        m_timeframeParams[2].timeframe = PERIOD_M15;
        m_timeframeParams[2].atr_multiplier = 2.0;
        m_timeframeParams[2].risk_reward_ratio = 2.0;
        m_timeframeParams[2].max_holding_time = 8;
        m_timeframeParams[2].signal_threshold = 0.6;
        m_timeframeParams[2].llm_weight = 0.4;
        m_timeframeParams[2].volume_threshold = 1.0;
        m_timeframeParams[2].breakout_threshold = 0.001;
        m_timeframeParams[2].trend_strength_threshold = 0.6;
        m_timeframeParams[2].max_positions = 3;
        m_timeframeParams[2].stop_loss_atr = 1.5;
        m_timeframeParams[2].take_profit_atr = 3.0;
        
        // M30参数
        m_timeframeParams[3].timeframe = PERIOD_M30;
        m_timeframeParams[3].atr_multiplier = 2.2;
        m_timeframeParams[3].risk_reward_ratio = 2.2;
        m_timeframeParams[3].max_holding_time = 12;
        m_timeframeParams[3].signal_threshold = 0.55;
        m_timeframeParams[3].llm_weight = 0.45;
        m_timeframeParams[3].volume_threshold = 0.9;
        m_timeframeParams[3].breakout_threshold = 0.0012;
        m_timeframeParams[3].trend_strength_threshold = 0.65;
        m_timeframeParams[3].max_positions = 3;
        m_timeframeParams[3].stop_loss_atr = 1.8;
        m_timeframeParams[3].take_profit_atr = 4.0;
        
        // H1参数
        m_timeframeParams[4].timeframe = PERIOD_H1;
        m_timeframeParams[4].atr_multiplier = 2.5;
        m_timeframeParams[4].risk_reward_ratio = 2.5;
        m_timeframeParams[4].max_holding_time = 24;
        m_timeframeParams[4].signal_threshold = 0.5;
        m_timeframeParams[4].llm_weight = 0.5;
        m_timeframeParams[4].volume_threshold = 0.8;
        m_timeframeParams[4].breakout_threshold = 0.0015;
        m_timeframeParams[4].trend_strength_threshold = 0.7;
        m_timeframeParams[4].max_positions = 4;
        m_timeframeParams[4].stop_loss_atr = 2.0;
        m_timeframeParams[4].take_profit_atr = 5.0;
        
        // H4参数
        m_timeframeParams[5].timeframe = PERIOD_H4;
        m_timeframeParams[5].atr_multiplier = 3.0;
        m_timeframeParams[5].risk_reward_ratio = 3.0;
        m_timeframeParams[5].max_holding_time = 48;
        m_timeframeParams[5].signal_threshold = 0.45;
        m_timeframeParams[5].llm_weight = 0.6;
        m_timeframeParams[5].volume_threshold = 0.7;
        m_timeframeParams[5].breakout_threshold = 0.002;
        m_timeframeParams[5].trend_strength_threshold = 0.75;
        m_timeframeParams[5].max_positions = 5;
        m_timeframeParams[5].stop_loss_atr = 2.5;
        m_timeframeParams[5].take_profit_atr = 7.5;
        
        // D1参数
        m_timeframeParams[6].timeframe = PERIOD_D1;
        m_timeframeParams[6].atr_multiplier = 3.5;
        m_timeframeParams[6].risk_reward_ratio = 3.5;
        m_timeframeParams[6].max_holding_time = 168;
        m_timeframeParams[6].signal_threshold = 0.4;
        m_timeframeParams[6].llm_weight = 0.7;
        m_timeframeParams[6].volume_threshold = 0.6;
        m_timeframeParams[6].breakout_threshold = 0.003;
        m_timeframeParams[6].trend_strength_threshold = 0.8;
        m_timeframeParams[6].max_positions = 6;
        m_timeframeParams[6].stop_loss_atr = 3.0;
        m_timeframeParams[6].take_profit_atr = 10.5;
    }
    
    // 加载配置文件
    void LoadConfiguration()
    {
        // 这里可以从外部文件加载配置
        // 简化版本使用默认配置
    }
    
    // 获取默认参数
    TimeframeParams GetDefaultParams()
    {
        TimeframeParams params;
        params.timeframe = PERIOD_H1;
        params.atr_multiplier = 2.5;
        params.risk_reward_ratio = 2.5;
        params.max_holding_time = 24;
        params.signal_threshold = 0.5;
        params.llm_weight = 0.5;
        params.volume_threshold = 0.8;
        params.breakout_threshold = 0.0015;
        params.trend_strength_threshold = 0.7;
        params.max_positions = 4;
        params.stop_loss_atr = 2.0;
        params.take_profit_atr = 5.0;
        
        return params;
    }
    
    // 更新波动率调整
    void UpdateVolatilityAdjustment()
    {
        double currentATR = GetCurrentATR();
        double avgATR = GetAverageATR(20);
        
        if(avgATR <= 0) return;
        
        double volatilityRatio = currentATR / avgATR;
        
        if(volatilityRatio > 1.5)
        {
            // 高波动率
            m_volatilityAdjustment = 0.8;
        }
        else if(volatilityRatio < 0.7)
        {
            // 低波动率
            m_volatilityAdjustment = 1.2;
        }
        else
        {
            // 正常波动率
            m_volatilityAdjustment = 1.0;
        }
    }
    
    // 更新市场条件调整
    void UpdateMarketConditionAdjustment()
    {
        double trendStrength = GetTrendStrength();
        
        if(trendStrength > 0.6)
        {
            // 趋势市场
            m_marketConditionAdjustment = 1.1;
        }
        else if(trendStrength < 0.2)
        {
            // 震荡市场
            m_marketConditionAdjustment = 0.9;
        }
        else
        {
            // 混合市场
            m_marketConditionAdjustment = 1.0;
        }
    }
    
    // 获取当前ATR
    double GetCurrentATR()
    {
        double atr[];
        ArraySetAsSeries(atr, true);
        
        int atrHandle = iATR(Symbol(), m_currentTimeframe, 14);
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
        
        int atrHandle = iATR(Symbol(), m_currentTimeframe, 14);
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
    
    // 获取趋势强度
    double GetTrendStrength()
    {
        double maFast[], maSlow[];
        ArraySetAsSeries(maFast, true);
        ArraySetAsSeries(maSlow, true);
        
        int maFastHandle = iMA(Symbol(), m_currentTimeframe, 10, 0, MODE_SMA, PRICE_CLOSE);
        int maSlowHandle = iMA(Symbol(), m_currentTimeframe, 20, 0, MODE_SMA, PRICE_CLOSE);
        
        if(maFastHandle == INVALID_HANDLE || maSlowHandle == INVALID_HANDLE)
        {
            return 0.0;
        }
        
        if(CopyBuffer(maFastHandle, 0, 0, 1, maFast) <= 0 ||
           CopyBuffer(maSlowHandle, 0, 0, 1, maSlow) <= 0)
        {
            IndicatorRelease(maFastHandle);
            IndicatorRelease(maSlowHandle);
            return 0.0;
        }
        
        double trendStrength = MathAbs(maFast[0] - maSlow[0]) / maSlow[0];
        
        IndicatorRelease(maFastHandle);
        IndicatorRelease(maSlowHandle);
        
        return trendStrength;
    }
};
