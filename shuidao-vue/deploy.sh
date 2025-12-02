#!/bin/bash

# Vue前端一键部署脚本
# 使用方法: bash deploy.sh

set -e

echo "🚀 开始部署Vue前端..."
echo "================================"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 检查Docker是否安装
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker未安装，请先安装Docker${NC}"
    exit 1
fi

# 检查Docker Compose是否安装
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ Docker Compose未安装，请先安装Docker Compose${NC}"
    exit 1
fi

# 停止并删除旧容器
echo -e "${YELLOW}📦 停止旧容器...${NC}"
docker-compose down 2>/dev/null || true

# 清理旧镜像（可选）
read -p "是否清理旧镜像？(y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${YELLOW}🗑️  清理旧镜像...${NC}"
    docker rmi shuidao-vue:latest 2>/dev/null || true
fi

# 构建新镜像
echo -e "${YELLOW}🔨 构建Docker镜像...${NC}"
docker build -t shuidao-vue:latest .

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ 镜像构建失败${NC}"
    exit 1
fi

# 创建网络（如果不存在）
echo -e "${YELLOW}🌐 创建Docker网络...${NC}"
docker network create shuidao-network 2>/dev/null || echo "网络已存在，跳过创建"

# 创建日志目录
mkdir -p logs/nginx

# 启动容器
echo -e "${YELLOW}🚀 启动Docker容器...${NC}"
docker-compose up -d

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ 容器启动失败${NC}"
    exit 1
fi

# 等待容器启动
echo -e "${YELLOW}⏳ 等待容器启动...${NC}"
sleep 5

# 检查容器状态
if docker ps | grep -q shuidao-vue; then
    echo -e "${GREEN}✅ 部署成功！${NC}"
    echo "================================"
    echo "📊 容器状态："
    docker ps | grep shuidao-vue
    echo ""
    echo "🌐 访问地址："
    echo "   http://localhost"
    echo "   http://119.91.136.214 (如果在服务器上)"
    echo ""
    echo "📝 查看日志："
    echo "   docker-compose logs -f"
    echo ""
    echo "🛑 停止服务："
    echo "   docker-compose down"
else
    echo -e "${RED}❌ 容器启动失败，请查看日志${NC}"
    echo "查看日志命令: docker-compose logs"
    exit 1
fi
