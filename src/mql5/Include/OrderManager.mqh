//+------------------------------------------------------------------+
//|                                                OrderManager.mqh |
//|                                  Copyright 2024, Trading System |
//|                                             https://trading.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, Trading System"
#property link      "https://trading.com"
#property version   "1.00"
#property description "订单管理器"

//+------------------------------------------------------------------+
//| 订单管理器类                                                       |
//+------------------------------------------------------------------+
class COrderManager
{
private:
    bool m_initialized;
    string m_symbol;
    int m_magicNumber;
    int m_slippage;
    
    // 订单统计
    int m_totalOrders;
    int m_pendingOrders;
    int m_openPositions;
    
    // 追踪止损设置
    bool m_trailingStopEnabled;
    double m_trailingDistance;
    double m_breakevenDistance;
    
public:
    // 构造函数
    COrderManager()
    {
        m_initialized = false;
        m_symbol = "";
        m_magicNumber = 0;
        m_slippage = 3;
        
        m_totalOrders = 0;
        m_pendingOrders = 0;
        m_openPositions = 0;
        
        m_trailingStopEnabled = true;
        m_trailingDistance = 20;
        m_breakevenDistance = 30;
    }
    
    // 析构函数
    ~COrderManager()
    {
        // 清理资源
    }
    
    // 初始化
    bool Initialize(string symbol, int magicNumber, int slippage)
    {
        m_symbol = symbol;
        m_magicNumber = magicNumber;
        m_slippage = slippage;
        
        m_initialized = true;
        return true;
    }
    
    // 开买单
    bool OpenBuy(double volume, double stopLoss, double takeProfit)
    {
        if(!m_initialized) return false;
        
        double ask = SymbolInfoDouble(m_symbol, SYMBOL_ASK);
        
        // 规范化价格
        double tickSize = SymbolInfoDouble(m_symbol, SYMBOL_TRADE_TICK_SIZE);
        stopLoss = NormalizeDouble(stopLoss / tickSize, 0) * tickSize;
        takeProfit = NormalizeDouble(takeProfit / tickSize, 0) * tickSize;
        
        // 检查价格有效性
        if(stopLoss >= ask || takeProfit <= ask)
        {
            Print("止损止盈价格无效");
            return false;
        }
        
        // 执行买单
        MqlTradeRequest request = {};
        MqlTradeResult result = {};
        
        request.action = TRADE_ACTION_DEAL;
        request.symbol = m_symbol;
        request.volume = volume;
        request.type = ORDER_TYPE_BUY;
        request.price = ask;
        request.sl = stopLoss;
        request.tp = takeProfit;
        request.deviation = m_slippage;
        request.magic = m_magicNumber;
        request.comment = "LivermoreEA Buy";
        request.type_filling = ORDER_FILLING_FOK;
        
        bool success = OrderSend(request, result);
        
        if(success && result.retcode == TRADE_RETCODE_DONE)
        {
            Print("买单执行成功: 价格=", DoubleToString(result.price, 5), 
                  " 数量=", DoubleToString(result.volume, 2));
            return true;
        }
        else
        {
            Print("买单执行失败: 错误代码=", result.retcode);
            return false;
        }
    }
    
    // 开卖单
    bool OpenSell(double volume, double stopLoss, double takeProfit)
    {
        if(!m_initialized) return false;
        
        double bid = SymbolInfoDouble(m_symbol, SYMBOL_BID);
        
        // 规范化价格
        double tickSize = SymbolInfoDouble(m_symbol, SYMBOL_TRADE_TICK_SIZE);
        stopLoss = NormalizeDouble(stopLoss / tickSize, 0) * tickSize;
        takeProfit = NormalizeDouble(takeProfit / tickSize, 0) * tickSize;
        
        // 检查价格有效性
        if(stopLoss <= bid || takeProfit >= bid)
        {
            Print("止损止盈价格无效");
            return false;
        }
        
        // 执行卖单
        MqlTradeRequest request = {};
        MqlTradeResult result = {};
        
        request.action = TRADE_ACTION_DEAL;
        request.symbol = m_symbol;
        request.volume = volume;
        request.type = ORDER_TYPE_SELL;
        request.price = bid;
        request.sl = stopLoss;
        request.tp = takeProfit;
        request.deviation = m_slippage;
        request.magic = m_magicNumber;
        request.comment = "LivermoreEA Sell";
        request.type_filling = ORDER_FILLING_FOK;
        
        bool success = OrderSend(request, result);
        
        if(success && result.retcode == TRADE_RETCODE_DONE)
        {
            Print("卖单执行成功: 价格=", DoubleToString(result.price, 5), 
                  " 数量=", DoubleToString(result.volume, 2));
            return true;
        }
        else
        {
            Print("卖单执行失败: 错误代码=", result.retcode);
            return false;
        }
    }
    
    // 修改订单
    bool ModifyOrder(ulong ticket, double stopLoss, double takeProfit)
    {
        MqlTradeRequest request = {};
        MqlTradeResult result = {};
        
        request.action = TRADE_ACTION_SLTP;
        request.order = ticket;
        request.symbol = m_symbol;
        request.sl = stopLoss;
        request.tp = takeProfit;
        
        bool success = OrderSend(request, result);
        
        if(success && result.retcode == TRADE_RETCODE_DONE)
        {
            Print("订单修改成功: 票号=", ticket);
            return true;
        }
        else
        {
            Print("订单修改失败: 票号=", ticket, " 错误代码=", result.retcode);
            return false;
        }
    }
    
    // 关闭持仓
    bool ClosePosition(ulong ticket, double volume = 0)
    {
        if(!PositionSelectByTicket(ticket)) return false;
        
        ENUM_POSITION_TYPE positionType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
        double positionVolume = PositionGetDouble(POSITION_VOLUME);
        
        if(volume <= 0 || volume >= positionVolume)
        {
            volume = positionVolume; // 全部平仓
        }
        
        MqlTradeRequest request = {};
        MqlTradeResult result = {};
        
        request.action = TRADE_ACTION_DEAL;
        request.position = ticket;
        request.symbol = m_symbol;
        request.volume = volume;
        request.deviation = m_slippage;
        request.magic = m_magicNumber;
        
        if(positionType == POSITION_TYPE_BUY)
        {
            request.type = ORDER_TYPE_SELL;
            request.price = SymbolInfoDouble(m_symbol, SYMBOL_BID);
        }
        else
        {
            request.type = ORDER_TYPE_BUY;
            request.price = SymbolInfoDouble(m_symbol, SYMBOL_ASK);
        }
        
        bool success = OrderSend(request, result);
        
        if(success && result.retcode == TRADE_RETCODE_DONE)
        {
            Print("持仓关闭成功: 票号=", ticket, " 数量=", DoubleToString(volume, 2));
            return true;
        }
        else
        {
            Print("持仓关闭失败: 票号=", ticket, " 错误代码=", result.retcode);
            return false;
        }
    }
    
    // 关闭所有持仓
    bool CloseAllPositions()
    {
        bool success = true;
        
        for(int i = PositionsTotal() - 1; i >= 0; i--)
        {
            if(PositionSelectByIndex(i))
            {
                ulong ticket = PositionGetInteger(POSITION_TICKET);
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    if(!ClosePosition(ticket))
                    {
                        success = false;
                    }
                }
            }
        }
        
        return success;
    }
    
    // 检查持仓时间
    void CheckHoldingTime(int maxHours)
    {
        datetime currentTime = TimeCurrent();
        
        for(int i = PositionsTotal() - 1; i >= 0; i--)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    datetime openTime = (datetime)PositionGetInteger(POSITION_TIME);
                    int holdingHours = (int)((currentTime - openTime) / 3600);
                    
                    if(holdingHours > maxHours)
                    {
                        ulong ticket = PositionGetInteger(POSITION_TICKET);
                        Print("持仓时间过长，强制平仓: 票号=", ticket, " 持仓时间=", holdingHours, "小时");
                        ClosePosition(ticket);
                    }
                }
            }
        }
    }
    
    // 更新追踪止损
    void UpdateTrailingStop(double trailingDistance)
    {
        if(!m_trailingStopEnabled) return;
        
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ulong ticket = PositionGetInteger(POSITION_TICKET);
                    ENUM_POSITION_TYPE positionType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
                    double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
                    double currentPrice = PositionGetDouble(POSITION_PRICE_CURRENT);
                    double currentSL = PositionGetDouble(POSITION_SL);
                    
                    double newSL = 0.0;
                    bool needModify = false;
                    
                    if(positionType == POSITION_TYPE_BUY)
                    {
                        double profit = currentPrice - openPrice;
                        if(profit > trailingDistance)
                        {
                            newSL = currentPrice - trailingDistance;
                            if(newSL > currentSL)
                            {
                                needModify = true;
                            }
                        }
                    }
                    else if(positionType == POSITION_TYPE_SELL)
                    {
                        double profit = openPrice - currentPrice;
                        if(profit > trailingDistance)
                        {
                            newSL = currentPrice + trailingDistance;
                            if(newSL < currentSL || currentSL == 0)
                            {
                                needModify = true;
                            }
                        }
                    }
                    
                    if(needModify)
                    {
                        double currentTP = PositionGetDouble(POSITION_TP);
                        ModifyOrder(ticket, newSL, currentTP);
                    }
                }
            }
        }
    }
    
    // 检查部分平仓
    void CheckPartialClose()
    {
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    ulong ticket = PositionGetInteger(POSITION_TICKET);
                    ENUM_POSITION_TYPE positionType = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
                    double openPrice = PositionGetDouble(POSITION_PRICE_OPEN);
                    double currentPrice = PositionGetDouble(POSITION_PRICE_CURRENT);
                    double volume = PositionGetDouble(POSITION_VOLUME);
                    double takeProfit = PositionGetDouble(POSITION_TP);
                    
                    // 检查是否达到第一个目标
                    if(takeProfit > 0)
                    {
                        double profitRatio = 0.0;
                        
                        if(positionType == POSITION_TYPE_BUY)
                        {
                            profitRatio = (currentPrice - openPrice) / (takeProfit - openPrice);
                        }
                        else
                        {
                            profitRatio = (openPrice - currentPrice) / (openPrice - takeProfit);
                        }
                        
                        // 如果达到50%的目标，平仓30%
                        if(profitRatio >= 0.5 && volume > 0.01)
                        {
                            double closeVolume = volume * 0.3;
                            ClosePosition(ticket, closeVolume);
                        }
                    }
                }
            }
        }
    }
    
    // 获取持仓数量
    int GetOpenPositions()
    {
        int count = 0;
        
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    count++;
                }
            }
        }
        
        return count;
    }
    
    // 获取总持仓价值
    double GetTotalExposure()
    {
        double totalExposure = 0.0;
        
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    double volume = PositionGetDouble(POSITION_VOLUME);
                    double price = PositionGetDouble(POSITION_PRICE_CURRENT);
                    totalExposure += volume * price;
                }
            }
        }
        
        return totalExposure;
    }
    
    // 获取持仓盈亏
    double GetTotalPnL()
    {
        double totalPnL = 0.0;
        
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    totalPnL += PositionGetDouble(POSITION_PROFIT);
                }
            }
        }
        
        return totalPnL;
    }
    
    // 检查是否有足够保证金
    bool CheckMargin()
    {
        double margin = AccountInfoDouble(ACCOUNT_MARGIN);
        double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
        double equity = AccountInfoDouble(ACCOUNT_EQUITY);
        
        // 检查保证金水平
        if(equity > 0)
        {
            double marginLevel = (equity / margin) * 100;
            if(marginLevel < 150) // 保证金水平低于150%
            {
                Print("保证金水平过低: ", DoubleToString(marginLevel, 2), "%");
                return false;
            }
        }
        
        return true;
    }
    
    // 设置追踪止损参数
    void SetTrailingStop(bool enabled, double distance, double breakevenDistance)
    {
        m_trailingStopEnabled = enabled;
        m_trailingDistance = distance;
        m_breakevenDistance = breakevenDistance;
    }
    
    // 获取订单统计
    void GetOrderStatistics(int &totalOrders, int &pendingOrders, int &openPositions)
    {
        totalOrders = 0;
        pendingOrders = 0;
        openPositions = 0;
        
        // 统计持仓
        for(int i = 0; i < PositionsTotal(); i++)
        {
            if(PositionSelectByIndex(i))
            {
                if(PositionGetString(POSITION_SYMBOL) == m_symbol && 
                   PositionGetInteger(POSITION_MAGIC) == m_magicNumber)
                {
                    openPositions++;
                }
            }
        }
        
        // 统计挂单
        for(int i = 0; i < OrdersTotal(); i++)
        {
            if(OrderSelectByIndex(i))
            {
                if(OrderGetString(ORDER_SYMBOL) == m_symbol && 
                   OrderGetInteger(ORDER_MAGIC) == m_magicNumber)
                {
                    pendingOrders++;
                }
            }
        }
        
        totalOrders = openPositions + pendingOrders;
    }
};
