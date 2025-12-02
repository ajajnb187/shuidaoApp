#!/bin/bash

# Vue前端一键部署脚本（使用dist文件夹）
# 使用方法: bash deploy-simple.sh

set -e

echo "🚀 开始部署Vue前端..."
echo "================================"

# 停止并删除旧容器
echo "📦 停止旧容器..."
docker-compose -f docker-compose.simple.yml down 2>/dev/null || true

# 删除旧镜像（可选）
echo "🗑️  删除旧镜像..."
docker rmi shuidao-vue:latest 2>/dev/null || true

# 构建新镜像
echo "🔨 构建Docker镜像..."
docker build -f Dockerfile.simple -t shuidao-vue:latest .

if [ $? -ne 0 ]; then
    echo "❌ 镜像构建失败"
    exit 1
fi

# 创建网络（如果不存在）
echo "🌐 创建Docker网络..."
docker network create shuidao-network 2>/dev/null || echo "网络已存在，跳过创建"

# 启动容器
echo "🚀 启动Docker容器..."
docker-compose -f docker-compose.simple.yml up -d

if [ $? -ne 0 ]; then
    echo "❌ 容器启动失败"
    exit 1
fi

# 等待容器启动
echo "⏳ 等待容器启动..."
sleep 3

# 检查容器状态
if docker ps | grep -q shuidao-vue; then
    echo "================================"
    echo "✅ 部署成功！"
    echo ""
    echo "📊 容器状态："
    docker ps | grep shuidao-vue
    echo ""
    echo "🌐 访问地址："
    echo "   http://localhost"
    echo "   http://119.91.136.214"
    echo ""
    echo "📝 查看日志："
    echo "   docker-compose -f docker-compose.simple.yml logs -f"
    echo ""
    echo "🛑 停止服务："
    echo "   docker-compose -f docker-compose.simple.yml down"
    echo "================================"
else
    echo "❌ 容器启动失败，请查看日志"
    docker-compose -f docker-compose.simple.yml logs
    exit 1
fi
