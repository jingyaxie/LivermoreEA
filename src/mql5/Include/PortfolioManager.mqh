//+------------------------------------------------------------------+
//|                                              PortfolioManager.mqh |
//|                                  Copyright 2024, LivermoreEA     |
//|                                             https://livermoreea.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, LivermoreEA"
#property link      "https://livermoreea.com"
#property version   "1.00"
#property strict

#include "RiskManager.mqh"
#include "SignalGenerator.mqh"
#include "OrderManager.mqh"

//+------------------------------------------------------------------+
//| 组合管理器类 - 管理多个货币对的交易组合                           |
//+------------------------------------------------------------------+
class CPortfolioManager
{
private:
    // 货币对管理器数组
    CCurrencyPairManager* m_currency_managers[];
    
    // 相关性矩阵
    double m_correlation_matrix[][];
    
    // 组合配置
    struct PortfolioConfig
    {
        double max_total_positions;      // 最大总仓位
        double max_positions_per_pair;   // 每个货币对最大仓位
        double correlation_limit;        // 相关性限制
        int max_pairs;                   // 最大货币对数量
        bool enable_correlation_filter;  // 启用相关性过滤
    } m_config;
    
    // 组合状态
    struct PortfolioStatus
    {
        double total_positions;          // 当前总仓位
        double total_pnl;                // 当前总盈亏
        double total_risk;               // 当前总风险
        int active_pairs;                // 活跃货币对数量
        datetime last_update;            // 最后更新时间
    } m_status;
    
    // 相关性分析器
    CCorrelationAnalyzer* m_correlation_analyzer;
    
    // 风险分配器
    CRiskDistributor* m_risk_distributor;
    
    // 信号协调器
    CSignalCoordinator* m_signal_coordinator;

public:
    // 构造函数
    CPortfolioManager()
    {
        m_correlation_analyzer = new CCorrelationAnalyzer();
        m_risk_distributor = new CRiskDistributor();
        m_signal_coordinator = new CSignalCoordinator();
        
        // 初始化配置
        InitializeConfig();
    }
    
    // 析构函数
    ~CPortfolioManager()
    {
        delete m_correlation_analyzer;
        delete m_risk_distributor;
        delete m_signal_coordinator;
        
        // 清理货币对管理器
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            delete m_currency_managers[i];
        }
    }
    
    // 初始化配置
    void InitializeConfig()
    {
        m_config.max_total_positions = 0.20;
        m_config.max_positions_per_pair = 3;
        m_config.correlation_limit = 0.7;
        m_config.max_pairs = 5;
        m_config.enable_correlation_filter = true;
        
        // 从配置文件加载
        LoadConfig();
    }
    
    // 加载配置
    void LoadConfig()
    {
        string config_file = "Files/LivermoreEA/currency_pair_config.json";
        if(FileIsExist(config_file))
        {
            // 读取配置文件
            int handle = FileOpen(config_file, FILE_READ|FILE_TXT);
            if(handle != INVALID_HANDLE)
            {
                string content = "";
                while(!FileIsEnding(handle))
                {
                    content += FileReadString(handle);
                }
                FileClose(handle);
                
                // 解析JSON配置
                ParseConfig(content);
            }
        }
    }
    
    // 解析配置
    void ParseConfig(string json_content)
    {
        // 这里应该实现JSON解析
        // 简化实现，直接设置默认值
        Print("加载组合配置完成");
    }
    
    // 添加货币对管理器
    bool AddCurrencyPair(string symbol, CCurrencyPairManager* manager)
    {
        if(ArraySize(m_currency_managers) >= m_config.max_pairs)
        {
            Print("已达到最大货币对数量限制: ", m_config.max_pairs);
            return false;
        }
        
        // 检查是否已存在
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].GetSymbol() == symbol)
            {
                Print("货币对已存在: ", symbol);
                return false;
            }
        }
        
        // 添加到数组
        int size = ArraySize(m_currency_managers);
        ArrayResize(m_currency_managers, size + 1);
        m_currency_managers[size] = manager;
        
        // 更新相关性矩阵
        UpdateCorrelationMatrix();
        
        Print("添加货币对成功: ", symbol);
        return true;
    }
    
    // 移除货币对管理器
    bool RemoveCurrencyPair(string symbol)
    {
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].GetSymbol() == symbol)
            {
                // 移除管理器
                delete m_currency_managers[i];
                
                // 重新整理数组
                for(int j = i; j < ArraySize(m_currency_managers) - 1; j++)
                {
                    m_currency_managers[j] = m_currency_managers[j + 1];
                }
                ArrayResize(m_currency_managers, ArraySize(m_currency_managers) - 1);
                
                // 更新相关性矩阵
                UpdateCorrelationMatrix();
                
                Print("移除货币对成功: ", symbol);
                return true;
            }
        }
        
        Print("未找到货币对: ", symbol);
        return false;
    }
    
    // 更新相关性矩阵
    void UpdateCorrelationMatrix()
    {
        int size = ArraySize(m_currency_managers);
        ArrayResize(m_correlation_matrix, size, size);
        
        // 计算相关性
        for(int i = 0; i < size; i++)
        {
            for(int j = 0; j < size; j++)
            {
                if(i == j)
                {
                    m_correlation_matrix[i][j] = 1.0;
                }
                else
                {
                    m_correlation_matrix[i][j] = m_correlation_analyzer.CalculateCorrelation(
                        m_currency_managers[i].GetSymbol(),
                        m_currency_managers[j].GetSymbol()
                    );
                }
            }
        }
    }
    
    // 处理多货币对信号
    void ProcessSignals()
    {
        // 收集所有货币对的信号
        CSignalInfo signals[];
        CollectSignals(signals);
        
        // 相关性过滤
        if(m_config.enable_correlation_filter)
        {
            FilterCorrelatedSignals(signals);
        }
        
        // 风险分配
        DistributeRisk(signals);
        
        // 执行交易
        ExecuteTrades(signals);
        
        // 更新状态
        UpdateStatus();
    }
    
    // 收集信号
    void CollectSignals(CSignalInfo& signals[])
    {
        int total_signals = 0;
        
        // 计算总信号数
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].HasSignal())
            {
                total_signals++;
            }
        }
        
        ArrayResize(signals, total_signals);
        
        // 收集信号
        int signal_index = 0;
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].HasSignal())
            {
                signals[signal_index] = m_currency_managers[i].GetSignal();
                signal_index++;
            }
        }
    }
    
    // 过滤相关信号
    void FilterCorrelatedSignals(CSignalInfo& signals[])
    {
        int size = ArraySize(signals);
        
        for(int i = 0; i < size; i++)
        {
            for(int j = i + 1; j < size; j++)
            {
                double correlation = GetCorrelation(signals[i].symbol, signals[j].symbol);
                
                if(MathAbs(correlation) > m_config.correlation_limit)
                {
                    // 选择信号更强的
                    if(signals[i].confidence < signals[j].confidence)
                    {
                        signals[i].enabled = false;
                    }
                    else
                    {
                        signals[j].enabled = false;
                    }
                }
            }
        }
    }
    
    // 风险分配
    void DistributeRisk(CSignalInfo& signals[])
    {
        m_risk_distributor.DistributeRisk(signals, m_correlation_matrix, m_config);
    }
    
    // 执行交易
    void ExecuteTrades(CSignalInfo& signals[])
    {
        for(int i = 0; i < ArraySize(signals); i++)
        {
            if(signals[i].enabled)
            {
                // 找到对应的货币对管理器
                CCurrencyPairManager* manager = GetManagerBySymbol(signals[i].symbol);
                if(manager != NULL)
                {
                    manager->ExecuteSignal(signals[i]);
                }
            }
        }
    }
    
    // 根据符号获取管理器
    CCurrencyPairManager* GetManagerBySymbol(string symbol)
    {
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].GetSymbol() == symbol)
            {
                return m_currency_managers[i];
            }
        }
        return NULL;
    }
    
    // 获取相关性
    double GetCorrelation(string symbol1, string symbol2)
    {
        int index1 = GetManagerIndex(symbol1);
        int index2 = GetManagerIndex(symbol2);
        
        if(index1 >= 0 && index2 >= 0)
        {
            return m_correlation_matrix[index1][index2];
        }
        
        return 0.0;
    }
    
    // 获取管理器索引
    int GetManagerIndex(string symbol)
    {
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].GetSymbol() == symbol)
            {
                return i;
            }
        }
        return -1;
    }
    
    // 更新状态
    void UpdateStatus()
    {
        m_status.total_positions = 0;
        m_status.total_pnl = 0;
        m_status.total_risk = 0;
        m_status.active_pairs = 0;
        
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].IsActive())
            {
                m_status.total_positions += m_currency_managers[i].GetTotalPositions();
                m_status.total_pnl += m_currency_managers[i].GetTotalPnL();
                m_status.total_risk += m_currency_managers[i].GetTotalRisk();
                m_status.active_pairs++;
            }
        }
        
        m_status.last_update = TimeCurrent();
    }
    
    // 获取组合状态
    PortfolioStatus GetStatus()
    {
        return m_status;
    }
    
    // 检查风险限制
    bool CheckRiskLimits()
    {
        // 检查总仓位限制
        if(m_status.total_positions > m_config.max_total_positions)
        {
            Print("超过最大总仓位限制: ", m_status.total_positions);
            return false;
        }
        
        // 检查总风险限制
        if(m_status.total_risk > m_config.max_total_positions * 0.5)
        {
            Print("超过最大总风险限制: ", m_status.total_risk);
            return false;
        }
        
        return true;
    }
    
    // 紧急停止所有交易
    void EmergencyStop()
    {
        Print("执行紧急停止所有交易");
        
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            m_currency_managers[i].EmergencyStop();
        }
        
        UpdateStatus();
    }
    
    // 生成组合报告
    string GenerateReport()
    {
        string report = "=== LivermoreEA 组合报告 ===\n";
        report += "总仓位: " + DoubleToString(m_status.total_positions * 100, 2) + "%\n";
        report += "总盈亏: " + DoubleToString(m_status.total_pnl, 2) + "\n";
        report += "总风险: " + DoubleToString(m_status.total_risk * 100, 2) + "%\n";
        report += "活跃货币对: " + IntegerToString(m_status.active_pairs) + "\n";
        report += "最后更新: " + TimeToString(m_status.last_update) + "\n\n";
        
        // 各货币对详情
        for(int i = 0; i < ArraySize(m_currency_managers); i++)
        {
            if(m_currency_managers[i].IsActive())
            {
                report += m_currency_managers[i].GenerateReport() + "\n";
            }
        }
        
        return report;
    }
};

//+------------------------------------------------------------------+
//| 货币对管理器类 - 管理单个货币对的交易                             |
//+------------------------------------------------------------------+
class CCurrencyPairManager
{
private:
    string m_symbol;
    bool m_enabled;
    double m_weight;
    double m_max_position_size;
    
    // 策略引擎
    CStrategyEngine* m_strategy_engine;
    
    // 风险管理器
    CRiskManager* m_risk_manager;
    
    // 信号生成器
    CSignalGenerator* m_signal_generator;
    
    // 订单管理器
    COrderManager* m_order_manager;

public:
    // 构造函数
    CCurrencyPairManager(string symbol, double weight = 1.0)
    {
        m_symbol = symbol;
        m_weight = weight;
        m_enabled = true;
        m_max_position_size = 0.05;
        
        // 初始化组件
        m_strategy_engine = new CStrategyEngine(symbol);
        m_risk_manager = new CRiskManager(symbol);
        m_signal_generator = new CSignalGenerator(symbol);
        m_order_manager = new COrderManager(symbol);
    }
    
    // 析构函数
    ~CCurrencyPairManager()
    {
        delete m_strategy_engine;
        delete m_risk_manager;
        delete m_signal_generator;
        delete m_order_manager;
    }
    
    // 获取符号
    string GetSymbol()
    {
        return m_symbol;
    }
    
    // 检查是否有信号
    bool HasSignal()
    {
        return m_signal_generator.HasSignal();
    }
    
    // 获取信号
    CSignalInfo GetSignal()
    {
        return m_signal_generator.GetSignal();
    }
    
    // 执行信号
    void ExecuteSignal(CSignalInfo signal)
    {
        if(!m_enabled) return;
        
        // 风险检查
        if(!m_risk_manager.CheckRisk(signal))
        {
            Print("风险检查失败: ", m_symbol);
            return;
        }
        
        // 执行订单
        m_order_manager.ExecuteSignal(signal);
    }
    
    // 检查是否活跃
    bool IsActive()
    {
        return m_enabled && m_order_manager.HasPositions();
    }
    
    // 获取总仓位
    double GetTotalPositions()
    {
        return m_order_manager.GetTotalPositions() * m_weight;
    }
    
    // 获取总盈亏
    double GetTotalPnL()
    {
        return m_order_manager.GetTotalPnL();
    }
    
    // 获取总风险
    double GetTotalRisk()
    {
        return m_risk_manager.GetTotalRisk();
    }
    
    // 紧急停止
    void EmergencyStop()
    {
        m_order_manager.CloseAllPositions();
    }
    
    // 生成报告
    string GenerateReport()
    {
        string report = "货币对: " + m_symbol + "\n";
        report += "权重: " + DoubleToString(m_weight * 100, 2) + "%\n";
        report += "仓位: " + DoubleToString(GetTotalPositions() * 100, 2) + "%\n";
        report += "盈亏: " + DoubleToString(GetTotalPnL(), 2) + "\n";
        report += "风险: " + DoubleToString(GetTotalRisk() * 100, 2) + "%\n";
        
        return report;
    }
};

//+------------------------------------------------------------------+
//| 相关性分析器类                                                     |
//+------------------------------------------------------------------+
class CCorrelationAnalyzer
{
public:
    // 计算相关性
    double CalculateCorrelation(string symbol1, string symbol2, int period = 100)
    {
        // 获取价格数据
        double prices1[], prices2[];
        ArrayResize(prices1, period);
        ArrayResize(prices2, period);
        
        // 填充价格数据
        for(int i = 0; i < period; i++)
        {
            prices1[i] = iClose(symbol1, PERIOD_H1, i);
            prices2[i] = iClose(symbol2, PERIOD_H1, i);
        }
        
        // 计算相关性
        return CalculatePearsonCorrelation(prices1, prices2, period);
    }
    
private:
    // 计算皮尔逊相关系数
    double CalculatePearsonCorrelation(double& prices1[], double& prices2[], int period)
    {
        double sum1 = 0, sum2 = 0, sum1_sq = 0, sum2_sq = 0, sum_xy = 0;
        
        for(int i = 0; i < period; i++)
        {
            sum1 += prices1[i];
            sum2 += prices2[i];
            sum1_sq += prices1[i] * prices1[i];
            sum2_sq += prices2[i] * prices2[i];
            sum_xy += prices1[i] * prices2[i];
        }
        
        double mean1 = sum1 / period;
        double mean2 = sum2 / period;
        
        double numerator = sum_xy - period * mean1 * mean2;
        double denominator = MathSqrt((sum1_sq - period * mean1 * mean1) * (sum2_sq - period * mean2 * mean2));
        
        if(denominator == 0) return 0;
        
        return numerator / denominator;
    }
};

//+------------------------------------------------------------------+
//| 风险分配器类                                                       |
//+------------------------------------------------------------------+
class CRiskDistributor
{
public:
    // 分配风险
    void DistributeRisk(CSignalInfo& signals[], double& correlation_matrix[][], PortfolioConfig& config)
    {
        int size = ArraySize(signals);
        
        // 计算总风险预算
        double total_risk_budget = config.max_total_positions;
        
        // 根据相关性调整风险分配
        for(int i = 0; i < size; i++)
        {
            if(signals[i].enabled)
            {
                // 计算调整因子
                double adjustment_factor = CalculateAdjustmentFactor(i, signals, correlation_matrix);
                
                // 分配风险
                signals[i].position_size = MathMin(
                    signals[i].position_size * adjustment_factor,
                    config.max_positions_per_pair
                );
            }
        }
    }
    
private:
    // 计算调整因子
    double CalculateAdjustmentFactor(int index, CSignalInfo& signals[], double& correlation_matrix[][])
    {
        double total_correlation = 0;
        int count = 0;
        
        for(int i = 0; i < ArraySize(signals); i++)
        {
            if(i != index && signals[i].enabled)
            {
                total_correlation += MathAbs(correlation_matrix[index][i]);
                count++;
            }
        }
        
        if(count == 0) return 1.0;
        
        double avg_correlation = total_correlation / count;
        
        // 相关性越高，调整因子越小
        return 1.0 - avg_correlation * 0.5;
    }
};

//+------------------------------------------------------------------+
//| 信号协调器类                                                       |
//+------------------------------------------------------------------+
class CSignalCoordinator
{
public:
    // 协调信号
    void CoordinateSignals(CSignalInfo& signals[])
    {
        // 按置信度排序
        SortSignalsByConfidence(signals);
        
        // 优先级调整
        AdjustPriorities(signals);
    }
    
private:
    // 按置信度排序
    void SortSignalsByConfidence(CSignalInfo& signals[])
    {
        int size = ArraySize(signals);
        
        for(int i = 0; i < size - 1; i++)
        {
            for(int j = i + 1; j < size; j++)
            {
                if(signals[i].confidence < signals[j].confidence)
                {
                    CSignalInfo temp = signals[i];
                    signals[i] = signals[j];
                    signals[j] = temp;
                }
            }
        }
    }
    
    // 调整优先级
    void AdjustPriorities(CSignalInfo& signals[])
    {
        int size = ArraySize(signals);
        
        for(int i = 0; i < size; i++)
        {
            signals[i].priority = size - i; // 置信度越高，优先级越高
        }
    }
};
