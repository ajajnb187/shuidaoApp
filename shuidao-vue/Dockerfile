# 多阶段构建
# 第一阶段：构建Vue项目
FROM node:20-alpine AS builder

# 设置工作目录
WORKDIR /app

# 复制package.json和package-lock.json
COPY package*.json ./

# 安装依赖（使用国内镜像加速）
RUN npm config set registry https://registry.npmmirror.com && \
    npm install

# 复制项目文件
COPY . .

# 构建生产环境代码
RUN npm run build

# 第二阶段：使用Nginx运行
FROM nginx:1.25-alpine

# 维护者信息
LABEL maintainer="shuidao-admin"
LABEL description="水稻病虫害智能诊断系统 - 管理员平台"

# 复制构建产物到nginx目录
COPY --from=builder /app/dist /usr/share/nginx/html

# 复制nginx配置文件
COPY nginx.conf /etc/nginx/nginx.conf

# 暴露80端口
EXPOSE 80

# 健康检查
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD wget --quiet --tries=1 --spider http://localhost/health || exit 1

# 启动nginx（前台运行）
CMD ["nginx", "-g", "daemon off;"]
