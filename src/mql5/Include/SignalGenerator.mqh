//+------------------------------------------------------------------+
//|                                              SignalGenerator.mqh |
//|                                  Copyright 2024, Trading System |
//|                                             https://trading.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading System"
#property link      "https://trading.com"
#property version   "1.00"
#property description "信号生成器 - 技术信号和LLM预测融合"

//+------------------------------------------------------------------+
//| 信号生成器类                                                       |
//+------------------------------------------------------------------+
class CSignalGenerator
{
private:
    bool m_initialized;
    bool m_llmEnabled;
    
    // 技术指标参数
    int m_atrPeriod;
    int m_rsiPeriod;
    int m_maFastPeriod;
    int m_maSlowPeriod;
    
    // LLM集成参数
    string m_llmApiUrl;
    string m_llmApiKey;
    double m_llmWeight;
    int m_llmTimeout;
    
    // 市场数据
    double m_atr[];
    double m_rsi[];
    double m_maFast[];
    double m_maSlow[];
    double m_high[];
    double m_low[];
    double m_close[];
    double m_volume[];
    
    // 信号强度
    double m_signalStrength;
    double m_confidence;
    
public:
    // 构造函数
    CSignalGenerator()
    {
        m_initialized = false;
        m_llmEnabled = false;
        m_signalStrength = 0.0;
        m_confidence = 0.0;
        
        // 默认参数
        m_atrPeriod = 14;
        m_rsiPeriod = 14;
        m_maFastPeriod = 10;
        m_maSlowPeriod = 20;
        m_llmWeight = 0.4;
        m_llmTimeout = 30;
    }
    
    // 析构函数
    ~CSignalGenerator()
    {
        // 清理资源
    }
    
    // 初始化
    bool Initialize(int atrPeriod, int rsiPeriod, int maFastPeriod, int maSlowPeriod)
    {
        m_atrPeriod = atrPeriod;
        m_rsiPeriod = rsiPeriod;
        m_maFastPeriod = maFastPeriod;
        m_maSlowPeriod = maSlowPeriod;
        
        // 初始化数组
        ArraySetAsSeries(m_atr, true);
        ArraySetAsSeries(m_rsi, true);
        ArraySetAsSeries(m_maFast, true);
        ArraySetAsSeries(m_maSlow, true);
        ArraySetAsSeries(m_high, true);
        ArraySetAsSeries(m_low, true);
        ArraySetAsSeries(m_close, true);
        ArraySetAsSeries(m_volume, true);
        
        m_initialized = true;
        return true;
    }
    
    // 设置LLM集成
    bool SetLLMIntegration(string apiUrl, string apiKey, double weight)
    {
        m_llmApiUrl = apiUrl;
        m_llmApiKey = apiKey;
        m_llmWeight = weight;
        m_llmEnabled = true;
        return true;
    }
    
    // 生成技术信号
    ENUM_SIGNAL_TYPE GenerateSignal()
    {
        if(!m_initialized) return SIGNAL_NONE;
        
        // 更新市场数据
        if(!UpdateMarketData()) return SIGNAL_NONE;
        
        // 计算各种信号
        ENUM_SIGNAL_TYPE breakoutSignal = GenerateBreakoutSignal();
        ENUM_SIGNAL_TYPE trendSignal = GenerateTrendSignal();
        ENUM_SIGNAL_TYPE reversalSignal = GenerateReversalSignal();
        ENUM_SIGNAL_TYPE volumeSignal = GenerateVolumeSignal();
        
        // 融合信号
        ENUM_SIGNAL_TYPE finalSignal = FuseTechnicalSignals(breakoutSignal, trendSignal, reversalSignal, volumeSignal);
        
        // 计算信号强度和置信度
        CalculateSignalStrength(finalSignal);
        
        return finalSignal;
    }
    
    // 获取LLM预测
    ENUM_SIGNAL_TYPE GetLLMPrediction()
    {
        if(!m_llmEnabled) return SIGNAL_NONE;
        
        // 这里应该调用LLM API
        // 由于MQL5的限制，实际实现需要通过外部程序或DLL
        // 这里提供框架代码
        
        string marketData = PrepareMarketDataForLLM();
        string prediction = CallLLMAPI(marketData);
        
        return ParseLLMPrediction(prediction);
    }
    
    // 融合技术信号和LLM信号
    ENUM_SIGNAL_TYPE FuseSignals(ENUM_SIGNAL_TYPE technicalSignal, ENUM_SIGNAL_TYPE llmSignal)
    {
        if(!m_llmEnabled || llmSignal == SIGNAL_NONE)
        {
            return technicalSignal;
        }
        
        // 计算融合权重
        double technicalWeight = 1.0 - m_llmWeight;
        
        // 简单的信号融合逻辑
        if(technicalSignal == llmSignal)
        {
            // 信号一致，增强信号强度
            m_signalStrength = MathMin(m_signalStrength * 1.5, 1.0);
            return technicalSignal;
        }
        else if(technicalSignal == SIGNAL_NONE)
        {
            // 只有LLM信号
            m_signalStrength = m_signalStrength * m_llmWeight;
            return llmSignal;
        }
        else if(llmSignal == SIGNAL_NONE)
        {
            // 只有技术信号
            m_signalStrength = m_signalStrength * technicalWeight;
            return technicalSignal;
        }
        else
        {
            // 信号冲突，降低信号强度
            m_signalStrength = m_signalStrength * 0.5;
            return SIGNAL_NONE;
        }
    }
    
    // 获取信号强度
    double GetSignalStrength()
    {
        return m_signalStrength;
    }
    
    // 获取置信度
    double GetConfidence()
    {
        return m_confidence;
    }
    
private:
    // 更新市场数据
    bool UpdateMarketData()
    {
        string symbol = Symbol();
        ENUM_TIMEFRAMES timeframe = Period();
        
        // 获取技术指标数据
        int atrHandle = iATR(symbol, timeframe, m_atrPeriod);
        int rsiHandle = iRSI(symbol, timeframe, m_rsiPeriod, PRICE_CLOSE);
        int maFastHandle = iMA(symbol, timeframe, m_maFastPeriod, 0, MODE_SMA, PRICE_CLOSE);
        int maSlowHandle = iMA(symbol, timeframe, m_maSlowPeriod, 0, MODE_SMA, PRICE_CLOSE);
        
        if(atrHandle == INVALID_HANDLE || rsiHandle == INVALID_HANDLE || 
           maFastHandle == INVALID_HANDLE || maSlowHandle == INVALID_HANDLE)
        {
            return false;
        }
        
        // 复制数据
        if(CopyBuffer(atrHandle, 0, 0, 100, m_atr) <= 0 ||
           CopyBuffer(rsiHandle, 0, 0, 100, m_rsi) <= 0 ||
           CopyBuffer(maFastHandle, 0, 0, 100, m_maFast) <= 0 ||
           CopyBuffer(maSlowHandle, 0, 0, 100, m_maSlow) <= 0)
        {
            return false;
        }
        
        // 获取价格数据
        if(CopyHigh(symbol, timeframe, 0, 100, m_high) <= 0 ||
           CopyLow(symbol, timeframe, 0, 100, m_low) <= 0 ||
           CopyClose(symbol, timeframe, 0, 100, m_close) <= 0 ||
           CopyTickVolume(symbol, timeframe, 0, 100, m_volume) <= 0)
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
    
    // 生成突破信号
    ENUM_SIGNAL_TYPE GenerateBreakoutSignal()
    {
        // 计算支撑阻力位
        double support = CalculateSupport();
        double resistance = CalculateResistance();
        
        double currentPrice = m_close[0];
        double breakoutThreshold = m_atr[0] * 0.5; // 使用ATR的一半作为突破阈值
        
        // 检查向上突破
        if(currentPrice > resistance + breakoutThreshold)
        {
            return SIGNAL_BUY;
        }
        
        // 检查向下突破
        if(currentPrice < support - breakoutThreshold)
        {
            return SIGNAL_SELL;
        }
        
        return SIGNAL_NONE;
    }
    
    // 生成趋势信号
    ENUM_SIGNAL_TYPE GenerateTrendSignal()
    {
        // 基于移动平均线判断趋势
        if(m_maFast[0] > m_maSlow[0] && m_maFast[1] <= m_maSlow[1])
        {
            // 金叉
            return SIGNAL_BUY;
        }
        else if(m_maFast[0] < m_maSlow[0] && m_maFast[1] >= m_maSlow[1])
        {
            // 死叉
            return SIGNAL_SELL;
        }
        
        return SIGNAL_NONE;
    }
    
    // 生成反转信号
    ENUM_SIGNAL_TYPE GenerateReversalSignal()
    {
        // 基于RSI判断反转
        if(m_rsi[0] < 30 && m_rsi[1] >= 30)
        {
            // RSI从超卖区域回升
            return SIGNAL_BUY;
        }
        else if(m_rsi[0] > 70 && m_rsi[1] <= 70)
        {
            // RSI从超买区域回落
            return SIGNAL_SELL;
        }
        
        return SIGNAL_NONE;
    }
    
    // 生成成交量信号
    ENUM_SIGNAL_TYPE GenerateVolumeSignal()
    {
        // 计算平均成交量
        double avgVolume = 0.0;
        for(int i = 1; i <= 20; i++)
        {
            avgVolume += m_volume[i];
        }
        avgVolume /= 20.0;
        
        // 检查成交量异常
        if(m_volume[0] > avgVolume * 2.0)
        {
            // 成交量放大，可能是突破信号
            if(m_close[0] > m_close[1])
            {
                return SIGNAL_BUY;
            }
            else
            {
                return SIGNAL_SELL;
            }
        }
        
        return SIGNAL_NONE;
    }
    
    // 融合技术信号
    ENUM_SIGNAL_TYPE FuseTechnicalSignals(ENUM_SIGNAL_TYPE breakoutSignal, 
                                         ENUM_SIGNAL_TYPE trendSignal, 
                                         ENUM_SIGNAL_TYPE reversalSignal, 
                                         ENUM_SIGNAL_TYPE volumeSignal)
    {
        int buySignals = 0;
        int sellSignals = 0;
        
        // 统计各种信号
        if(breakoutSignal == SIGNAL_BUY) buySignals++;
        else if(breakoutSignal == SIGNAL_SELL) sellSignals++;
        
        if(trendSignal == SIGNAL_BUY) buySignals++;
        else if(trendSignal == SIGNAL_SELL) sellSignals++;
        
        if(reversalSignal == SIGNAL_BUY) buySignals++;
        else if(reversalSignal == SIGNAL_SELL) sellSignals++;
        
        if(volumeSignal == SIGNAL_BUY) buySignals++;
        else if(volumeSignal == SIGNAL_SELL) sellSignals++;
        
        // 判断最终信号
        if(buySignals > sellSignals && buySignals >= 2)
        {
            return SIGNAL_BUY;
        }
        else if(sellSignals > buySignals && sellSignals >= 2)
        {
            return SIGNAL_SELL;
        }
        
        return SIGNAL_NONE;
    }
    
    // 计算信号强度
    void CalculateSignalStrength(ENUM_SIGNAL_TYPE signal)
    {
        if(signal == SIGNAL_NONE)
        {
            m_signalStrength = 0.0;
            m_confidence = 0.0;
            return;
        }
        
        // 基于技术指标计算信号强度
        double strength = 0.0;
        
        // ATR强度
        double atrStrength = MathMin(m_atr[0] / m_atr[20], 2.0) / 2.0;
        
        // RSI强度
        double rsiStrength = 0.0;
        if(signal == SIGNAL_BUY && m_rsi[0] < 50)
        {
            rsiStrength = (50.0 - m_rsi[0]) / 50.0;
        }
        else if(signal == SIGNAL_SELL && m_rsi[0] > 50)
        {
            rsiStrength = (m_rsi[0] - 50.0) / 50.0;
        }
        
        // 移动平均线强度
        double maStrength = MathAbs(m_maFast[0] - m_maSlow[0]) / m_maSlow[0];
        
        // 综合强度
        strength = (atrStrength + rsiStrength + maStrength) / 3.0;
        
        m_signalStrength = MathMin(strength, 1.0);
        m_confidence = m_signalStrength * 0.8; // 置信度略低于信号强度
    }
    
    // 计算支撑位
    double CalculateSupport()
    {
        double minLow = m_low[0];
        for(int i = 1; i < 20; i++)
        {
            if(m_low[i] < minLow)
            {
                minLow = m_low[i];
            }
        }
        return minLow;
    }
    
    // 计算阻力位
    double CalculateResistance()
    {
        double maxHigh = m_high[0];
        for(int i = 1; i < 20; i++)
        {
            if(m_high[i] > maxHigh)
            {
                maxHigh = m_high[i];
            }
        }
        return maxHigh;
    }
    
    // 准备LLM市场数据
    string PrepareMarketDataForLLM()
    {
        // 构建JSON格式的市场数据
        string json = "{";
        json += "\"symbol\":\"" + Symbol() + "\",";
        json += "\"timeframe\":\"" + EnumToString(Period()) + "\",";
        json += "\"price_data\":{";
        json += "\"current_price\":" + DoubleToString(m_close[0], 5) + ",";
        json += "\"high\":" + DoubleToString(m_high[0], 5) + ",";
        json += "\"low\":" + DoubleToString(m_low[0], 5) + ",";
        json += "\"volume\":" + DoubleToString(m_volume[0], 0);
        json += "},";
        json += "\"indicators\":{";
        json += "\"atr\":" + DoubleToString(m_atr[0], 5) + ",";
        json += "\"rsi\":" + DoubleToString(m_rsi[0], 2) + ",";
        json += "\"ma_fast\":" + DoubleToString(m_maFast[0], 5) + ",";
        json += "\"ma_slow\":" + DoubleToString(m_maSlow[0], 5);
        json += "}";
        json += "}";
        
        return json;
    }
    
    // 调用LLM API
    string CallLLMAPI(string marketData)
    {
        // 这里应该实现HTTP请求调用LLM API
        // 由于MQL5的限制，实际实现需要通过外部程序或DLL
        // 返回模拟的预测结果
        
        return "{\"prediction\":\"BUY\",\"confidence\":0.75,\"reasoning\":\"Technical analysis suggests upward movement\"}";
    }
    
    // 解析LLM预测
    ENUM_SIGNAL_TYPE ParseLLMPrediction(string prediction)
    {
        // 解析JSON格式的预测结果
        if(StringFind(prediction, "\"prediction\":\"BUY\"") >= 0)
        {
            return SIGNAL_BUY;
        }
        else if(StringFind(prediction, "\"prediction\":\"SELL\"") >= 0)
        {
            return SIGNAL_SELL;
        }
        
        return SIGNAL_NONE;
    }
};

//+------------------------------------------------------------------+
//| 枚举定义                                                          |
//+------------------------------------------------------------------+
enum ENUM_SIGNAL_TYPE
{
    SIGNAL_NONE = 0,
    SIGNAL_BUY = 1,
    SIGNAL_SELL = 2
};
