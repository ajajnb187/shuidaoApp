# 📋 部署检查清单

## 部署前检查

### 1. 环境准备
- [ ] Docker已安装（`docker --version`）
- [ ] Docker Compose已安装（`docker-compose --version`）
- [ ] Git已安装（如需拉取代码）
- [ ] 端口80未被占用（`netstat -tulpn | grep :80`）

### 2. 配置文件检查
- [ ] `.env.production` 存在且配置正确
- [ ] `nginx.conf` 后端API地址正确（119.91.136.214:8084）
- [ ] `vite.config.js` build配置已添加
- [ ] `Dockerfile` 存在
- [ ] `docker-compose.yml` 存在
- [ ] `.dockerignore` 存在

### 3. 后端服务检查
- [ ] 后端服务正常运行（`curl http://119.91.136.214:8084/api/health`）
- [ ] 后端已配置CORS
- [ ] 后端已支持IP定位（X-Forwarded-For）

---

## 部署步骤

### 方式一：使用脚本（推荐）
```bash
chmod +x deploy.sh
./deploy.sh
```

### 方式二：手动执行
```bash
# 1. 构建镜像
docker build -t shuidao-vue:latest .

# 2. 创建网络（首次）
docker network create shuidao-network

# 3. 启动容器
docker-compose up -d

# 4. 查看日志
docker-compose logs -f
```

---

## 部署后验证

### 1. 容器状态
```bash
# 检查容器是否运行
docker ps | grep shuidao-vue
# ✅ 应该看到 STATUS 为 Up

# 检查健康状态
docker inspect shuidao-vue | grep -A 5 Health
# ✅ 应该显示 healthy
```

### 2. 网络连接
```bash
# 测试健康检查接口
curl http://localhost/health
# ✅ 应该返回: healthy

# 测试主页
curl -I http://localhost
# ✅ 应该返回: HTTP/1.1 200 OK
```

### 3. 日志检查
```bash
# 查看启动日志
docker-compose logs | grep -i error
# ✅ 不应该有错误信息

# 查看Nginx访问日志
docker exec shuidao-vue tail -n 20 /var/log/nginx/access.log
# ✅ 应该看到访问记录
```

### 4. 功能测试
- [ ] 浏览器访问 http://localhost 或 http://119.91.136.214
- [ ] 页面正常加载，无控制台错误
- [ ] 登录功能正常（API请求成功）
- [ ] 刷新页面不出现404（History模式）
- [ ] 静态资源（CSS/JS/图片）加载正常
- [ ] 上传文件功能正常（测试大文件）

### 5. API代理测试
```bash
# 测试API代理
curl http://localhost/api/health
# ✅ 应该返回后端健康检查结果

# 或在浏览器控制台
fetch('/api/health').then(r => r.text()).then(console.log)
```

---

## 性能检查

### 1. 响应时间
```bash
# 测试首页响应时间
curl -o /dev/null -s -w "Time: %{time_total}s\n" http://localhost
# ✅ 应该 < 1秒
```

### 2. 资源大小
```bash
# 检查构建产物大小
du -sh dist/
# ✅ 建议 < 5MB（不包含大图片）
```

### 3. 浏览器检查
- [ ] 打开浏览器开发者工具 → Network
- [ ] 刷新页面
- [ ] 检查资源加载时间
- [ ] 检查是否有404错误
- [ ] 检查Gzip是否生效（Response Headers中有 Content-Encoding: gzip）

---

## 安全检查

### 1. 响应头
```bash
curl -I http://localhost
```
检查是否包含：
- [ ] `X-Content-Type-Options: nosniff`
- [ ] `X-Frame-Options: SAMEORIGIN`
- [ ] `X-XSS-Protection: 1; mode=block`

### 2. 版本隐藏
```bash
curl -I http://localhost | grep Server
# ✅ 不应该显示详细的Nginx版本号
```

### 3. 敏感文件访问
```bash
# 测试是否可以访问敏感文件
curl http://localhost/.env
curl http://localhost/package.json
# ✅ 应该返回404或403
```

---

## 监控设置

### 1. 日志收集
```bash
# 检查日志目录
ls -lh logs/nginx/
# ✅ 应该有 access.log 和 error.log
```

### 2. 资源监控
```bash
# 查看容器资源使用
docker stats shuidao-vue --no-stream
# ✅ 内存使用应该 < 512MB
# ✅ CPU使用应该 < 50%
```

### 3. 磁盘空间
```bash
# 检查磁盘空间
df -h
# ✅ 确保有足够空间（建议 > 2GB可用）
```

---

## 常见问题检查

### ❌ 容器无法启动
```bash
# 检查日志
docker-compose logs

# 检查配置
docker run --rm -v $(pwd)/nginx.conf:/etc/nginx/nginx.conf nginx:1.25-alpine nginx -t

# 检查端口
netstat -tulpn | grep :80
```

### ❌ 页面无法访问
```bash
# 检查防火墙
firewall-cmd --list-ports          # CentOS/RHEL
ufw status                         # Ubuntu

# 检查容器网络
docker network inspect shuidao-network
```

### ❌ API请求失败
```bash
# 检查后端服务
curl http://119.91.136.214:8084/api/health

# 检查Nginx配置
docker exec shuidao-vue cat /etc/nginx/nginx.conf | grep proxy_pass

# 查看错误日志
docker exec shuidao-vue cat /var/log/nginx/error.log
```

### ❌ 刷新页面404
```bash
# 检查History模式配置
docker exec shuidao-vue cat /etc/nginx/nginx.conf | grep "try_files"
# ✅ 应该有: try_files $uri $uri/ /index.html;
```

---

## 回滚计划

### 如果部署失败，快速回滚：

```bash
# 1. 停止新容器
docker-compose down

# 2. 恢复旧镜像
docker tag shuidao-vue:old shuidao-vue:latest

# 3. 重新启动
docker-compose up -d

# 4. 验证
curl http://localhost/health
```

---

## 部署完成确认

全部检查完成后，确认以下事项：

- [ ] ✅ 容器正常运行
- [ ] ✅ 网站可以访问
- [ ] ✅ 登录功能正常
- [ ] ✅ API请求成功
- [ ] ✅ 页面刷新正常（无404）
- [ ] ✅ 静态资源加载正常
- [ ] ✅ 日志正常输出
- [ ] ✅ 性能指标正常
- [ ] ✅ 安全配置正确

---

## 📞 遇到问题？

1. 查看日志：`docker-compose logs -f`
2. 查看Nginx错误：`docker exec shuidao-vue cat /var/log/nginx/error.log`
3. 参考故障排查：[DEPLOYMENT.md](DEPLOYMENT.md)
4. 参考完整指南：[docs/Vue前端Docker部署指南.md](../docs/Vue前端Docker部署指南.md)

---

**检查完成日期**: _______  
**检查人**: _______  
**部署状态**: ☐ 成功 ☐ 失败 ☐ 部分成功
