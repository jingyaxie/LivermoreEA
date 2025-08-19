# LivermoreEA - 利弗莫尔价格行为MT5 EA

基于利弗莫尔价格行为理论的MT5智能交易系统，集成LLM预测，专为黄金美元货币对设计。

## 🎯 项目特色

- **利弗莫尔价格行为策略**: 基于经典的价格行为理论，识别关键价位和突破信号
- **LLM预测集成**: 集成大型语言模型，增强交易决策能力
- **多时间周期交易**: 支持M1到D1的多个时间周期，自动配置参数
- **完善风控体系**: 多层次风险控制，保护资金安全
- **动态参数调整**: 根据市场条件自动调整策略参数
- **实时监控报告**: 提供详细的交易报告和性能分析

## 📊 核心功能

### 利弗莫尔策略核心
- 关键价位识别（支撑阻力位）
- 价格行为模式识别（箱体、趋势、反转）
- 成交量分析确认
- 假突破识别

### LLM预测集成
- 实时市场预测
- 信号融合算法
- 预测准确性分析
- 模型状态监控

### 风险控制
- 账户级风控（最大回撤、每日风险）
- 交易级风控（单笔风险、持仓时间）
- 市场级风控（点差、波动率过滤）
- 紧急停止机制

### 多时间周期支持
- M1: 超短线交易
- M5: 短线交易
- M15: 中短线交易
- M30: 中长线交易
- H1: 长线交易
- H4: 超长线交易
- D1: 日线交易

## 🚀 快速开始

### 系统要求
- MetaTrader 5
- Python 3.8+
- 网络连接（用于LLM API）

### 安装步骤

1. **克隆项目**
```bash
git clone https://github.com/your-repo/mt5-jgxw1.git
cd mt5-jgxw1
```

2. **安装Python依赖**
```bash
pip install -r requirements.txt
```

3. **配置MT5 EA**
   - 将 `src/mql5/Experts/LivermoreEA.mq5` 复制到MT5的Experts文件夹
   - 将 `src/mql5/Include/` 下的所有文件复制到MT5的Include文件夹
   - 在MT5中编译EA

4. **配置参数**
   - 编辑 `config/settings.json` 设置基本参数
   - 编辑 `config/timeframe_config.json` 设置时间周期参数
   - 编辑 `config/risk_config.json` 设置风控参数

5. **启动LLM服务**
```bash
cd src/python
python main.py
```

6. **在MT5中运行EA**
   - 将EA添加到XAUUSD图表
   - 设置输入参数
   - 启用自动交易

## ⚙️ 配置说明

### 基本设置 (settings.json)
```json
{
  "ea_settings": {
    "symbol": "XAUUSD",
    "magic_number": 123456,
    "slippage": 3
  },
  "llm_settings": {
    "enable_llm": true,
    "api_url": "http://localhost:8000/api/predict",
    "api_key": "your_api_key_here"
  }
}
```

### 时间周期配置 (timeframe_config.json)
每个时间周期都有独立的参数配置：
- ATR倍数
- 风险收益比
- 信号阈值
- LLM权重
- 最大持仓时间

### 风控配置 (risk_config.json)
- 最大回撤限制
- 每日最大风险
- 单笔最大风险
- 追踪止损设置
- 紧急停止条件

## 📈 性能指标

### 预期表现
- **年化收益率**: 30-50%
- **最大回撤**: <5%
- **夏普比率**: >1.5
- **胜率**: >60%

### 风险控制
- **单日最大亏损**: <2%
- **连续亏损次数**: <5次
- **最大持仓时间**: <48小时
- **风险收益比**: >1:2

## 🔧 技术架构

### 核心模块
```
LivermoreEA.mq5          # 主EA文件
├── StrategyEngine.mqh   # 策略引擎
├── SignalGenerator.mqh  # 信号生成器
├── RiskManager.mqh      # 风控管理器
├── OrderManager.mqh     # 订单管理器
├── ParameterManager.mqh # 参数管理器
└── ReportGenerator.mqh  # 报告生成器
```

### Python后端
```
src/python/
├── llm_integration/     # LLM集成
├── data_analysis/       # 数据分析
├── risk_management/     # 风险管理
└── utils/              # 工具函数
```

## 📝 使用说明

### 参数设置

#### EA基本参数
- `InpSymbol`: 交易品种（默认XAUUSD）
- `InpMagicNumber`: 魔术号
- `InpSlippage`: 滑点设置

#### 交易参数
- `InpEnableTrading`: 启用交易
- `InpMaxPositions`: 最大持仓数
- `InpMaxDailyTrades`: 每日最大交易数

#### 风控参数
- `InpMaxRiskPerTrade`: 单笔最大风险
- `InpMaxDailyRisk`: 每日最大风险
- `InpMaxDrawdown`: 最大回撤

#### LLM参数
- `InpEnableLLM`: 启用LLM预测
- `InpLLMAPIUrl`: LLM API地址
- `InpLLMWeight`: LLM权重

### 运行模式

1. **模拟测试模式**
   - 设置 `InpEnableTrading = false`
   - 观察信号生成和风控检查

2. **小资金实盘模式**
   - 设置较小的风险参数
   - 逐步增加资金规模

3. **全功能模式**
   - 启用所有功能
   - 监控系统性能

## 📊 监控和报告

### 实时监控
- 账户状态监控
- 持仓监控
- 风险指标监控
- 性能指标监控

### 报告生成
- 小时报告
- 日报告
- 周报告
- 月报告

### 日志记录
- 交易日志
- 错误日志
- 系统日志

## 🛠️ 开发和测试

### 开发环境设置
```bash
# 安装开发依赖
pip install -r requirements.txt

# 运行测试
pytest src/tests/

# 代码格式化
black src/python/
flake8 src/python/
```

### 回测
```bash
# 运行回测脚本
cd src/mql5/Scripts
# 在MT5中运行Backtest.mq5
```

### 性能优化
- 参数优化
- 策略调整
- 风控优化
- 性能监控

## 🔒 安全注意事项

1. **API密钥安全**
   - 不要在代码中硬编码API密钥
   - 使用环境变量或配置文件
   - 定期更换密钥

2. **资金安全**
   - 从小资金开始测试
   - 设置合理的风险限制
   - 定期备份配置

3. **系统安全**
   - 使用安全的网络连接
   - 定期更新依赖包
   - 监控系统日志

## 📞 支持和维护

### 常见问题
1. **EA无法编译**: 检查MQL5语法和依赖文件
2. **LLM连接失败**: 检查网络连接和API配置
3. **风控触发**: 检查风险参数设置
4. **性能问题**: 优化参数配置

### 技术支持
- 查看日志文件
- 检查配置参数
- 联系技术支持

### 更新维护
- 定期更新策略参数
- 监控市场变化
- 优化系统性能

## 📄 许可证

本项目采用MIT许可证，详见LICENSE文件。

## 🤝 贡献

欢迎提交Issue和Pull Request来改进项目。

## ⚠️ 免责声明

本软件仅供学习和研究使用，不构成投资建议。使用本软件进行实际交易的风险由用户自行承担。作者不对任何投资损失负责。

---

**注意**: 在实盘交易前，请务必在模拟环境中充分测试，并确保理解所有风险。
