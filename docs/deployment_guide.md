# LivermoreEA 部署指南

本文档详细说明如何部署和配置LivermoreEA交易系统。

## 📋 部署前准备

### 系统要求

#### 硬件要求
- **CPU**: 至少4核心，推荐8核心以上
- **内存**: 至少8GB，推荐16GB以上
- **存储**: 至少50GB可用空间
- **网络**: 稳定的互联网连接，低延迟

#### 软件要求
- **操作系统**: Windows 10/11, Linux (Ubuntu 18.04+), macOS 10.15+
- **MetaTrader 5**: 最新版本
- **Python**: 3.8或更高版本
- **数据库**: MySQL 8.0+ 或 PostgreSQL 12+ (可选)
- **Redis**: 6.0+ (可选，用于缓存)

### 环境检查

```bash
# 检查Python版本
python --version

# 检查pip版本
pip --version

# 检查系统内存
free -h  # Linux
systeminfo | findstr "Total Physical Memory"  # Windows
```

## 🚀 部署步骤

### 1. 项目安装

```bash
# 克隆项目
git clone https://github.com/your-repo/mt5-jgxw1.git
cd mt5-jgxw1

# 创建虚拟环境
python -m venv venv

# 激活虚拟环境
# Windows
venv\Scripts\activate
# Linux/macOS
source venv/bin/activate

# 安装依赖
pip install -r requirements.txt
```

### 2. MT5配置

#### 2.1 安装EA文件
1. 打开MetaTrader 5
2. 导航到 `File` -> `Open Data Folder`
3. 将以下文件复制到相应目录：
   - `src/mql5/Experts/LivermoreEA.mq5` → `MQL5/Experts/`
   - `src/mql5/Include/*.mqh` → `MQL5/Include/`

#### 2.2 编译EA
1. 在MT5中打开 `MetaEditor` (F4)
2. 打开 `LivermoreEA.mq5`
3. 点击 `Compile` 按钮
4. 确保编译成功，没有错误

#### 2.3 配置图表
1. 打开XAUUSD图表
2. 设置时间周期为H1（推荐）
3. 将EA拖拽到图表上
4. 配置输入参数

### 3. 配置文件设置

#### 3.1 基本配置 (config/settings.json)
```json
{
  "ea_settings": {
    "name": "LivermoreEA",
    "version": "1.0.0",
    "symbol": "XAUUSD",
    "magic_number": 123456,
    "slippage": 3,
    "max_spread": 50
  },
  "llm_settings": {
    "enable_llm": true,
    "api_url": "http://localhost:8000/api/predict",
    "api_key": "your_actual_api_key",
    "timeout": 30,
    "retry_attempts": 3,
    "weight": 0.4
  }
}
```

#### 3.2 时间周期配置 (config/timeframe_config.json)
根据您的交易偏好调整参数：

```json
{
  "timeframe_parameters": {
    "H1": {
      "description": "长线交易",
      "atr_multiplier": 2.5,
      "risk_reward_ratio": 2.5,
      "max_holding_time": 24,
      "signal_threshold": 0.5,
      "llm_weight": 0.5,
      "max_positions": 4
    }
  }
}
```

#### 3.3 风控配置 (config/risk_config.json)
根据您的风险承受能力调整：

```json
{
  "account_risk_limits": {
    "max_drawdown": 0.05,
    "max_daily_loss": 0.02,
    "max_position_size": 0.20
  },
  "trade_risk_limits": {
    "max_risk_per_trade": 0.01,
    "min_risk_reward_ratio": 2.0,
    "max_holding_time_hours": 48
  }
}
```

### 4. LLM服务部署

#### 4.1 本地LLM服务
```bash
# 启动LLM服务
cd src/python
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

#### 4.2 云服务部署
```bash
# 使用Docker部署
docker build -t livermoreea-llm .
docker run -d -p 8000:8000 livermoreea-llm

# 或使用云服务
# AWS, Azure, GCP等
```

### 5. 数据库配置（可选）

#### 5.1 MySQL配置
```sql
CREATE DATABASE livermoreea;
CREATE USER 'livermoreea'@'localhost' IDENTIFIED BY 'password';
GRANT ALL PRIVILEGES ON livermoreea.* TO 'livermoreea'@'localhost';
FLUSH PRIVILEGES;
```

#### 5.2 更新数据库配置
```json
{
  "database": {
    "type": "mysql",
    "host": "localhost",
    "port": 3306,
    "database": "livermoreea",
    "username": "livermoreea",
    "password": "password"
  }
}
```

## 🔧 生产环境部署

### 1. VPS部署

#### 1.1 服务器选择
推荐配置：
- **CPU**: 4核心以上
- **内存**: 8GB以上
- **存储**: SSD 100GB以上
- **网络**: 低延迟，高带宽

#### 1.2 系统配置
```bash
# 更新系统
sudo apt update && sudo apt upgrade -y

# 安装必要软件
sudo apt install -y python3 python3-pip git nginx supervisor

# 配置防火墙
sudo ufw allow 22
sudo ufw allow 80
sudo ufw allow 443
sudo ufw enable
```

#### 1.3 应用部署
```bash
# 克隆项目
git clone https://github.com/your-repo/mt5-jgxw1.git
cd mt5-jgxw1

# 安装依赖
pip3 install -r requirements.txt

# 配置环境变量
cp .env.example .env
nano .env
```

#### 1.4 服务配置
```bash
# 配置Supervisor
sudo nano /etc/supervisor/conf.d/livermoreea.conf

[program:livermoreea]
command=/usr/bin/python3 /path/to/mt5-jgxw1/src/python/main.py
directory=/path/to/mt5-jgxw1
user=ubuntu
autostart=true
autorestart=true
stderr_logfile=/var/log/livermoreea.err.log
stdout_logfile=/var/log/livermoreea.out.log

# 启动服务
sudo supervisorctl reread
sudo supervisorctl update
sudo supervisorctl start livermoreea
```

### 2. Docker部署

#### 2.1 创建Dockerfile
```dockerfile
FROM python:3.9-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install -r requirements.txt

COPY . .

EXPOSE 8000

CMD ["python", "src/python/main.py"]
```

#### 2.2 Docker Compose配置
```yaml
version: '3.8'

services:
  livermoreea:
    build: .
    ports:
      - "8000:8000"
    environment:
      - DATABASE_URL=mysql://user:password@db:3306/livermoreea
    depends_on:
      - db
      - redis

  db:
    image: mysql:8.0
    environment:
      MYSQL_ROOT_PASSWORD: rootpassword
      MYSQL_DATABASE: livermoreea
      MYSQL_USER: livermoreea
      MYSQL_PASSWORD: password
    volumes:
      - mysql_data:/var/lib/mysql

  redis:
    image: redis:6-alpine
    volumes:
      - redis_data:/data

volumes:
  mysql_data:
  redis_data:
```

#### 2.3 启动服务
```bash
docker-compose up -d
```

### 3. 云服务部署

#### 3.1 AWS部署
```bash
# 使用AWS CLI
aws ec2 run-instances \
  --image-id ami-0c55b159cbfafe1f0 \
  --count 1 \
  --instance-type t3.medium \
  --key-name your-key-pair \
  --security-group-ids sg-xxxxxxxxx
```

#### 3.2 Azure部署
```bash
# 使用Azure CLI
az vm create \
  --resource-group livermoreea-rg \
  --name livermoreea-vm \
  --image UbuntuLTS \
  --size Standard_B2s \
  --admin-username azureuser \
  --generate-ssh-keys
```

## 🔒 安全配置

### 1. SSL证书配置
```bash
# 使用Let's Encrypt
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d your-domain.com
```

### 2. 防火墙配置
```bash
# 配置UFW
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 80
sudo ufw allow 443
sudo ufw enable
```

### 3. API密钥管理
```bash
# 使用环境变量
export LLM_API_KEY="your-secret-key"
export DATABASE_PASSWORD="your-db-password"

# 或使用密钥管理服务
# AWS Secrets Manager, Azure Key Vault等
```

## 📊 监控和日志

### 1. 日志配置
```python
# 配置日志
import logging

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('logs/livermoreea.log'),
        logging.StreamHandler()
    ]
)
```

### 2. 监控配置
```bash
# 使用Prometheus监控
# 配置Grafana仪表板
# 设置告警规则
```

### 3. 备份策略
```bash
# 数据库备份
mysqldump -u livermoreea -p livermoreea > backup_$(date +%Y%m%d).sql

# 配置文件备份
tar -czf config_backup_$(date +%Y%m%d).tar.gz config/

# 自动备份脚本
0 2 * * * /path/to/backup_script.sh
```

## 🧪 测试和验证

### 1. 功能测试
```bash
# 运行单元测试
pytest src/tests/

# 运行集成测试
pytest src/tests/integration/

# 运行性能测试
pytest src/tests/performance/
```

### 2. 回测验证
```bash
# 在MT5中运行回测
# 使用历史数据验证策略
# 分析回测结果
```

### 3. 模拟交易
```bash
# 使用模拟账户测试
# 验证风控机制
# 检查信号生成
```

## 🔧 故障排除

### 常见问题

#### 1. EA编译错误
```bash
# 检查MQL5语法
# 验证依赖文件
# 查看编译日志
```

#### 2. LLM连接失败
```bash
# 检查网络连接
# 验证API密钥
# 查看服务日志
```

#### 3. 数据库连接问题
```bash
# 检查数据库服务
# 验证连接参数
# 查看错误日志
```

### 日志分析
```bash
# 查看应用日志
tail -f logs/livermoreea.log

# 查看系统日志
journalctl -u livermoreea -f

# 查看错误日志
grep ERROR logs/livermoreea.log
```

## 📈 性能优化

### 1. 系统优化
```bash
# 优化内存使用
# 调整CPU调度
# 优化磁盘I/O
```

### 2. 应用优化
```bash
# 优化数据库查询
# 使用缓存
# 异步处理
```

### 3. 网络优化
```bash
# 使用CDN
# 优化API调用
# 减少网络延迟
```

## 🔄 更新和维护

### 1. 版本更新
```bash
# 备份当前版本
cp -r livermoreea livermoreea_backup

# 拉取最新代码
git pull origin main

# 更新依赖
pip install -r requirements.txt

# 重启服务
sudo supervisorctl restart livermoreea
```

### 2. 定期维护
```bash
# 清理日志文件
find logs/ -name "*.log" -mtime +30 -delete

# 优化数据库
mysqlcheck -u livermoreea -p livermoreea

# 更新系统包
sudo apt update && sudo apt upgrade
```

### 3. 监控告警
```bash
# 设置监控告警
# 配置邮件通知
# 设置SMS告警
```

---

**注意**: 在生产环境部署前，请务必在测试环境中充分验证所有配置和功能。
