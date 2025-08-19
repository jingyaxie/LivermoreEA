#!/bin/bash
# 本地部署脚本

set -e

echo "🚀 开始LivermoreEA本地部署..."

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 检查操作系统
OS=$(uname -s)
echo "检测到操作系统: $OS"

# 安装Python依赖
echo -e "${YELLOW}📦 安装Python依赖...${NC}"
python3 -m pip install --upgrade pip
python3 -m pip install -r requirements.txt

# 创建虚拟环境
echo -e "${YELLOW}🐍 创建Python虚拟环境...${NC}"
python3 -m venv venv
source venv/bin/activate

# 安装系统依赖 (Ubuntu/Debian)
if [[ "$OS" == "Linux" ]]; then
    echo -e "${YELLOW}📦 安装系统依赖...${NC}"
    sudo apt-get update
    sudo apt-get install -y \
        postgresql postgresql-contrib \
        redis-server \
        build-essential \
        libpq-dev \
        python3-dev
fi

# 安装系统依赖 (macOS)
if [[ "$OS" == "Darwin" ]]; then
    echo -e "${YELLOW}📦 安装系统依赖...${NC}"
    brew install postgresql redis
fi

# 创建配置文件
echo -e "${YELLOW}⚙️  创建配置文件...${NC}"
if [ ! -f .env ]; then
    cp .env.example .env
    echo -e "${GREEN}✓ 已创建.env配置文件，请编辑配置信息${NC}"
fi

# 创建数据库
echo -e "${YELLOW}🗄️  初始化数据库...${NC}"
if [[ "$OS" == "Linux" ]]; then
    sudo -u postgres createdb livermoreea
    sudo -u postgres psql -c "CREATE USER livermoreea WITH PASSWORD 'livermoreea123';"
    sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE livermoreea TO livermoreea;"
elif [[ "$OS" == "Darwin" ]]; then
    createdb livermoreea
fi

# 启动Redis
echo -e "${YELLOW}🔴 启动Redis服务...${NC}"
if [[ "$OS" == "Linux" ]]; then
    sudo systemctl start redis-server
    sudo systemctl enable redis-server
elif [[ "$OS" == "Darwin" ]]; then
    brew services start redis
fi

# 创建日志目录
echo -e "${YELLOW}📁 创建日志目录...${NC}"
mkdir -p logs
mkdir -p data

# 设置权限
echo -e "${YELLOW}🔐 设置文件权限...${NC}"
chmod +x scripts/*.sh
chmod +x scripts/*.py

echo -e "${GREEN}✅ 本地部署完成！${NC}"
echo -e "${YELLOW}📝 下一步：${NC}"
echo "1. 编辑 .env 文件配置API密钥"
echo "2. 运行 python scripts/check_environment.py 检查环境"
echo "3. 启动服务: python src/python/main.py"
