#!/bin/bash
# 轻量级部署脚本 - 适用于低配置环境

set -e

echo "🚀 LivermoreEA 轻量级部署 (低配置版本)"

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 检查系统资源
echo -e "${YELLOW}📊 检查系统资源...${NC}"
CPU_CORES=$(nproc)
MEMORY_GB=$(free -g | awk '/^Mem:/{print $2}')

echo "CPU核心数: $CPU_CORES"
echo "内存: ${MEMORY_GB}GB"

# 根据配置调整部署策略
if [ $CPU_CORES -lt 2 ] || [ $MEMORY_GB -lt 2 ]; then
    echo -e "${YELLOW}⚠️  检测到低配置系统，启用轻量级模式${NC}"
    LIGHTWEIGHT_MODE=true
else
    LIGHTWEIGHT_MODE=false
fi

# 安装Python依赖
echo -e "${YELLOW}📦 安装Python依赖...${NC}"
python3 -m pip install --upgrade pip
python3 -m pip install fastapi uvicorn requests pandas numpy python-dotenv

# 创建虚拟环境
echo -e "${YELLOW}🐍 创建Python虚拟环境...${NC}"
python3 -m venv venv
source venv/bin/activate

# 轻量级数据库选择
if [ "$LIGHTWEIGHT_MODE" = true ]; then
    echo -e "${YELLOW}🗄️  使用SQLite数据库 (轻量级)${NC}"
    python3 -m pip install aiosqlite
    DB_TYPE="sqlite"
else
    echo -e "${YELLOW}🗄️  安装PostgreSQL...${NC}"
    sudo apt-get update
    sudo apt-get install -y postgresql postgresql-contrib
    DB_TYPE="postgresql"
fi

# 轻量级缓存选择
if [ "$LIGHTWEIGHT_MODE" = true ]; then
    echo -e "${YELLOW}🔴 使用内存缓存 (轻量级)${NC}"
    CACHE_TYPE="memory"
else
    echo -e "${YELLOW}🔴 安装Redis...${NC}"
    sudo apt-get install -y redis-server
    CACHE_TYPE="redis"
fi

# 创建配置文件
echo -e "${YELLOW}⚙️  创建配置文件...${NC}"
cat > config/lightweight_settings.json << EOF
{
  "deployment_mode": "lightweight",
  "database": {
    "type": "$DB_TYPE",
    "sqlite_path": "data/livermoreea.db"
  },
  "cache": {
    "type": "$CACHE_TYPE"
  },
  "llm": {
    "enable_caching": true,
    "cache_ttl": 300,
    "max_concurrent_requests": 2
  },
  "monitoring": {
    "enabled": false,
    "log_level": "WARNING"
  },
  "trading": {
    "max_positions": 2,
    "max_daily_trades": 5,
    "enable_backtesting": false
  }
}
EOF

# 创建数据目录
mkdir -p data logs

# 设置权限
chmod +x scripts/*.sh
chmod +x scripts/*.py

echo -e "${GREEN}✅ 轻量级部署完成！${NC}"
echo -e "${YELLOW}📝 配置说明:${NC}"
echo "- 数据库: $DB_TYPE"
echo "- 缓存: $CACHE_TYPE"
echo "- 监控: 已禁用"
echo "- 并发限制: 已降低"
echo ""
echo "下一步:"
echo "1. 编辑 config/lightweight_settings.json"
echo "2. 启动服务: python src/python/main_lightweight.py"
