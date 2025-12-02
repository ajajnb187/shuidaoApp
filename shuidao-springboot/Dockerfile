# 主应用 Dockerfile
# 使用debian基础镜像，更容易从国内镜像拉取
FROM debian:12-slim

# 配置国内apt源（腾讯云镜像，速度快）
RUN sed -i 's/deb.debian.org/mirrors.aliyun.com/g' /etc/apt/sources.list.d/debian.sources && \
    sed -i 's|security.debian.org/debian-security|mirrors.aliyun.com/debian-security|g' /etc/apt/sources.list.d/debian.sources

# 安装 OpenJDK 17、Python 3 和必要工具
RUN apt-get update && apt-get install -y \
    openjdk-17-jdk \
    python3 \
    python3-pip \
    python3-venv \
    wget \
    curl \
    && rm -rf /var/lib/apt/lists/*

# 设置Java环境变量
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH=$JAVA_HOME/bin:$PATH

# 创建应用目录
WORKDIR /app

# 复制 Python 脚本和模型
COPY src/main/resources/python ./python
COPY src/main/resources/model ./model

# 创建 Python 虚拟环境并安装依赖（使用阿里云PyPI镜像加速）
RUN python3 -m venv /app/venv && \
    /app/venv/bin/pip config set global.index-url https://mirrors.aliyun.com/pypi/simple/ && \
    /app/venv/bin/pip config set install.trusted-host mirrors.aliyun.com && \
    /app/venv/bin/pip install --upgrade pip && \
    /app/venv/bin/pip install -r python/requirements.txt

# 复制 JAR 包
COPY target/shuidao-springboot-0.0.1-SNAPSHOT.jar app.jar

# 暴露端口
EXPOSE 8084 8888

# 设置环境变量
ENV JAVA_OPTS="-Xms512m -Xmx2g"

# 启动命令
ENTRYPOINT ["sh", "-c", "java ${JAVA_OPTS} -jar /app/app.jar"]
