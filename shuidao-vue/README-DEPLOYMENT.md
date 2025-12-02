# 🚀 快速部署指南

## 一键部署

### Linux/Mac

```bash
chmod +x deploy.sh && ./deploy.sh
```

### Windows

```powershell
docker build -t shuidao-vue:latest .
docker network create shuidao-network
docker-compose up -d
```

## NPM命令

```bash
npm run docker:build    # 构建镜像
npm run docker:run      # 启动容器
npm run docker:logs     # 查看日志
npm run docker:stop     # 停止容器
```

## 验证部署

```bash
# 检查容器状态
docker ps | grep shuidao-vue

# 访问网站
http://localhost

# 健康检查
curl http://localhost/health
```

## 详细文档

📖 [完整部署指南](DEPLOYMENT.md)  
📖 [Docker部署详解](../docs/Vue前端Docker部署指南.md)

---

**端口**: 80  
**后端API**: http://119.91.136.214:8084  
**路由模式**: History
