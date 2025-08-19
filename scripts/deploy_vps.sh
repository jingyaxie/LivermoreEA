#!/bin/bash
# VPS部署脚本

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 配置变量
VPS_IP=${VPS_IP:-""}
VPS_USER=${VPS_USER:-"root"}
SSH_KEY=${SSH_KEY:-"~/.ssh/id_rsa"}
DOMAIN=${DOMAIN:-""}

echo -e "${BLUE}🚀 LivermoreEA VPS部署脚本${NC}"
echo "=================================="

# 检查参数
if [ -z "$VPS_IP" ]; then
    echo -e "${RED}❌ 请设置VPS_IP环境变量${NC}"
    echo "使用方法: VPS_IP=your_ip ./scripts/deploy_vps.sh"
    exit 1
fi

echo -e "${YELLOW}📋 部署信息:${NC}"
echo "VPS IP: $VPS_IP"
echo "用户: $VPS_USER"
echo "SSH密钥: $SSH_KEY"
echo "域名: $DOMAIN"

# 确认部署
read -p "确认开始部署? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}部署已取消${NC}"
    exit 0
fi

echo -e "${YELLOW}🔧 开始VPS部署...${NC}"

# 1. 连接到VPS并安装Docker
echo -e "${YELLOW}📦 安装Docker...${NC}"
ssh -i $SSH_KEY $VPS_USER@$VPS_IP << 'EOF'
    # 更新系统
    sudo apt-get update
    sudo apt-get upgrade -y
    
    # 安装Docker
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    sudo usermod -aG docker $USER
    
    # 安装Docker Compose
    sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
    
    # 安装Nginx
    sudo apt-get install -y nginx certbot python3-certbot-nginx
    
    # 创建项目目录
    mkdir -p /opt/livermoreea
    cd /opt/livermoreea
EOF

# 2. 复制项目文件
echo -e "${YELLOW}📁 复制项目文件...${NC}"
scp -i $SSH_KEY -r . $VPS_USER@$VPS_IP:/opt/livermoreea/

# 3. 配置环境变量
echo -e "${YELLOW}⚙️  配置环境变量...${NC}"
ssh -i $SSH_KEY $VPS_USER@$VPS_IP << 'EOF'
    cd /opt/livermoreea
    
    # 创建环境配置文件
    if [ ! -f .env ]; then
        cp config/env.example .env
        echo "请编辑 .env 文件配置API密钥"
    fi
    
    # 设置文件权限
    chmod +x scripts/*.sh
    chmod +x scripts/*.py
EOF

# 4. 配置Nginx
if [ ! -z "$DOMAIN" ]; then
    echo -e "${YELLOW}🌐 配置Nginx...${NC}"
    ssh -i $SSH_KEY $VPS_USER@$VPS_IP << EOF
        # 创建Nginx配置
        sudo tee /etc/nginx/sites-available/livermoreea << 'NGINX_CONFIG'
server {
    listen 80;
    server_name $DOMAIN;
    
    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
    
    location /grafana {
        proxy_pass http://localhost:3000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
NGINX_CONFIG
        
        # 启用站点
        sudo ln -sf /etc/nginx/sites-available/livermoreea /etc/nginx/sites-enabled/
        sudo nginx -t
        sudo systemctl reload nginx
        
        # 配置SSL证书
        sudo certbot --nginx -d $DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN
EOF
fi

# 5. 启动服务
echo -e "${YELLOW}🚀 启动服务...${NC}"
ssh -i $SSH_KEY $VPS_USER@$VPS_IP << 'EOF'
    cd /opt/livermoreea
    
    # 构建并启动Docker服务
    docker-compose up -d --build
    
    # 等待服务启动
    echo "等待服务启动..."
    sleep 30
    
    # 检查服务状态
    docker-compose ps
EOF

# 6. 验证部署
echo -e "${YELLOW}✅ 验证部署...${NC}"
ssh -i $SSH_KEY $VPS_USER@$VPS_IP << 'EOF'
    cd /opt/livermoreea
    
    # 检查API健康状态
    echo "检查API健康状态..."
    curl -f http://localhost:8000/health || echo "API服务未启动"
    
    # 检查数据库连接
    echo "检查数据库连接..."
    docker-compose exec postgres pg_isready -U livermoreea || echo "数据库连接失败"
    
    # 检查Redis连接
    echo "检查Redis连接..."
    docker-compose exec redis redis-cli ping || echo "Redis连接失败"
EOF

echo -e "${GREEN}✅ VPS部署完成！${NC}"
echo -e "${YELLOW}📝 下一步：${NC}"
echo "1. 编辑 /opt/livermoreea/.env 文件配置API密钥"
echo "2. 重启服务: docker-compose restart"
echo "3. 查看日志: docker-compose logs -f"
echo "4. 访问监控: http://$VPS_IP:3000 (Grafana)"
echo "5. 访问API: http://$VPS_IP:8000"

if [ ! -z "$DOMAIN" ]; then
    echo "6. 访问网站: https://$DOMAIN"
fi
