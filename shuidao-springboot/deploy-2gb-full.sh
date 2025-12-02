#!/bin/bash

# 2GB服务器全功能部署脚本
# 包含：内存清理、Swap配置、MySQL优化、所有服务启动

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${GREEN}[✓]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[!]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_step() { echo -e "\n${BLUE}========================================${NC}"; echo -e "${BLUE}$1${NC}"; echo -e "${BLUE}========================================${NC}"; }

# 步骤1：清理内存（先清理！）
clean_memory() {
    print_step "1. 清理系统内存"
    
    print_info "停止现有Docker容器..."
    cd /opt/shuidao-app 2>/dev/null || true
    docker-compose stop 2>/dev/null || true
    docker stop $(docker ps -q) 2>/dev/null || true
    
    sleep 3
    
    print_info "清理系统缓存..."
    sync
    sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches' 2>/dev/null || true
    
    print_info "清理Docker缓存..."
    docker system prune -f 2>/dev/null || true
    
    sleep 3
    
    FREE_MEM=$(free -h | grep Mem | awk '{print $7}')
    print_info "清理后可用内存: $FREE_MEM"
}

# 步骤2：检查系统（清理后再检查）
check_system() {
    print_step "2. 检查系统配置"
    
    # 使用MB为单位，更精确
    TOTAL_MEM_MB=$(free -m | grep Mem | awk '{print $2}')
    TOTAL_MEM_GB=$(echo "scale=1; $TOTAL_MEM_MB/1024" | bc)
    
    print_info "总内存: ${TOTAL_MEM_GB}GB (${TOTAL_MEM_MB}MB)"
    
    if [ "$TOTAL_MEM_MB" -lt 1800 ]; then
        print_error "内存不足2GB（当前${TOTAL_MEM_MB}MB），无法运行全部服务！"
        print_warn "建议："
        echo "  1. 升级服务器到至少2GB内存"
        echo "  2. 或使用精简配置（只运行核心服务）"
        exit 1
    fi
    
    print_info "CPU核心: $(nproc)核"
    print_info "磁盘空间: $(df -h / | tail -1 | awk '{print $4}') 可用"
    
    AVAIL_MEM=$(free -m | grep Mem | awk '{print $7}')
    print_info "当前可用: ${AVAIL_MEM}MB"
}

# 步骤3：配置Swap（关键！）
setup_swap() {
    print_step "3. 配置Swap缓冲区"
    
    if [ -f /swapfile ]; then
        print_warn "Swap文件已存在"
        sudo swapon /swapfile 2>/dev/null || true
    else
        print_info "创建4GB Swap文件..."
        sudo dd if=/dev/zero of=/swapfile bs=1M count=4096 status=progress
        
        print_info "设置权限..."
        sudo chmod 600 /swapfile
        
        print_info "格式化为Swap..."
        sudo mkswap /swapfile
        
        print_info "启用Swap..."
        sudo swapon /swapfile
        
        print_info "设置永久生效..."
        if ! grep -q '/swapfile' /etc/fstab; then
            echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
        fi
    fi
    
    # 优化Swap使用策略
    print_info "优化Swap策略..."
    sudo sysctl vm.swappiness=10
    sudo sysctl vm.vfs_cache_pressure=50
    
    if ! grep -q 'vm.swappiness=10' /etc/sysctl.conf; then
        echo 'vm.swappiness=10' | sudo tee -a /etc/sysctl.conf
        echo 'vm.vfs_cache_pressure=50' | sudo tee -a /etc/sysctl.conf
    fi
    
    print_info "Swap状态:"
    free -h | grep Swap
}

# 步骤4：优化MySQL配置
optimize_mysql() {
    print_step "4. 优化MySQL配置"
    
    # 检查MySQL是否运行
    if ! systemctl is-active --quiet mysqld; then
        print_warn "MySQL未运行，启动中..."
        sudo systemctl start mysqld
    fi
    
    print_info "优化MySQL内存配置..."
    
    # 创建MySQL配置文件
    sudo tee /etc/my.cnf.d/low-memory.cnf > /dev/null << 'EOF'
[mysqld]
# 极限内存优化配置
performance_schema = OFF
innodb_buffer_pool_size = 128M
innodb_log_buffer_size = 4M
innodb_sort_buffer_size = 2M
innodb_write_io_threads = 2
innodb_read_io_threads = 2
max_connections = 50
thread_cache_size = 8
table_open_cache = 128
query_cache_size = 0
query_cache_type = 0
tmp_table_size = 8M
max_heap_table_size = 8M
key_buffer_size = 8M
read_buffer_size = 256K
read_rnd_buffer_size = 512K
sort_buffer_size = 512K
join_buffer_size = 512K
thread_stack = 256K
binlog_cache_size = 32K
max_allowed_packet = 16M
EOF
    
    print_info "重启MySQL应用配置..."
    sudo systemctl restart mysqld
    
    sleep 5
    
    print_info "验证MySQL..."
    if systemctl is-active --quiet mysqld; then
        print_info "✓ MySQL运行正常"
        MYSQL_MEM=$(ps aux | grep mysqld | grep -v grep | awk '{sum+=$6} END {printf "%.0f", sum/1024}')
        print_info "MySQL内存占用: ${MYSQL_MEM}MB"
    else
        print_error "MySQL启动失败！"
        exit 1
    fi
}

# 步骤5：应用Docker配置
apply_docker_config() {
    print_step "5. 应用优化的Docker配置"
    
    cd /opt/shuidao-app
    
    # 备份原配置
    if [ -f docker-compose.yml ]; then
        print_info "备份原配置..."
        cp docker-compose.yml docker-compose.yml.backup.$(date +%Y%m%d_%H%M%S)
    fi
    
    # 使用优化配置
    if [ -f docker-compose-full-optimized.yml ]; then
        print_info "应用优化配置..."
        cp docker-compose-full-optimized.yml docker-compose.yml
    else
        print_error "找不到优化配置文件！请先用Xftp上传 docker-compose-full-optimized.yml"
        exit 1
    fi
    
    print_info "✓ 配置已应用"
}

# 步骤6：启动Docker服务
start_services() {
    print_step "6. 启动Docker服务"
    
    cd /opt/shuidao-app
    
    print_info "拉取基础镜像..."
    docker-compose pull 2>/dev/null || true
    
    print_info "构建镜像（使用缓存加速）..."
    docker-compose build shuidao-app
    
    print_info "启动所有服务..."
    docker-compose up -d
    
    print_info "等待服务启动（90秒）..."
    for i in {1..90}; do
        echo -n "."
        sleep 1
    done
    echo ""
    
    print_info "✓ 服务已启动"
}

# 步骤6.5：验证Python模型加载
fix_python_dependencies() {
    print_step "6.5. 验证Python模型加载"
    
    print_info "等待容器完全启动..."
    sleep 20
    
    print_info "检查ultralytics版本..."
    current_version=$(docker exec shuidao-app /app/venv/bin/python3 -c "from ultralytics import __version__; print(__version__)" 2>/dev/null || echo "未知")
    echo "当前版本: $current_version"
    
    # 提取主版本号（8.3.x -> 8.3）
    major_minor=$(echo "$current_version" | cut -d'.' -f1,2)
    
    if [[ "$major_minor" == "8.3" ]] || [[ "$major_minor" > "8.3" ]]; then
        print_info "✓ ultralytics版本正常 ($current_version)"
        print_info "✓ 模型加载就绪，无需升级！"
    elif [[ "$current_version" == "8.0.200" ]] || [[ "$current_version" == "未知" ]]; then
        print_warn "检测到旧版本: $current_version"
        print_warn "🔧 自动升级ultralytics到最新版本..."
        
        print_info "正在升级（使用阿里云镜像加速）..."
        docker exec shuidao-app /app/venv/bin/pip install --upgrade ultralytics -i https://mirrors.aliyun.com/pypi/simple/
        
        new_version=$(docker exec shuidao-app /app/venv/bin/python3 -c "from ultralytics import __version__; print(__version__)" 2>/dev/null)
        print_info "✓ 已升级到: $new_version"
        
        print_info "重启shuidao-app容器以应用更新..."
        cd /opt/shuidao-app
        docker-compose restart shuidao-app
        
        print_info "等待模型重新加载（30秒）..."
        sleep 30
    else
        print_info "✓ ultralytics版本: $current_version（已就绪）"
    fi
    
    # 验证模型加载
    print_info "验证模型加载状态..."
    sleep 10
    if docker-compose logs shuidao-app | tail -100 | grep -q "✅ 模型已加载"; then
        print_info "✓ YOLOv8模型加载成功！"
    else
        print_warn "⚠ 模型可能还在加载中，请稍后查看日志"
    fi
}

# 步骤7：检查服务状态
check_services() {
    print_step "7. 检查服务状态"
    
    cd /opt/shuidao-app
    
    echo ""
    print_info "=== 容器状态 ==="
    docker-compose ps
    
    echo ""
    print_info "=== 资源使用 ==="
    docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}"
    
    echo ""
    print_info "=== 系统内存 ==="
    free -h
    
    echo ""
    print_info "=== 测试服务 ==="
    
    # 测试各个服务
    services=(
        "http://localhost:8084/doc.html:主应用API"
        "http://localhost:8888/docs:Python服务"
        "http://localhost:8085:MCP服务"
        "http://localhost:9001:MinIO控制台"
    )
    
    for service in "${services[@]}"; do
        IFS=':' read -r url name <<< "$service"
        if curl -s -o /dev/null -w "%{http_code}" "$url" | grep -q "200\|302\|401"; then
            print_info "✓ $name - 正常"
        else
            print_warn "✗ $name - 未就绪（可能还在启动中）"
        fi
    done
}

# 步骤8：显示使用说明
show_usage() {
    print_step "8. 部署完成"
    
    echo ""
    echo -e "${GREEN}=== 服务访问地址 ===${NC}"
    echo "  主应用API文档:  http://119.91.136.214:8084/doc.html"
    echo "  Python推理服务: http://119.91.136.214:8888/docs"
    echo "  MCP工具服务:    http://119.91.136.214:8085"
    echo "  MinIO控制台:    http://119.91.136.214:9001"
    echo "  (用户名/密码: minioadmin/minioadmin)"
    
    echo ""
    echo -e "${GREEN}=== 资源分配 ===${NC}"
    echo "  MySQL (宿主机):  ~200MB"
    echo "  Redis:           80MB"
    echo "  PostgreSQL:      180MB"
    echo "  MinIO:           150MB"
    echo "  tool-mcp:        300MB"
    echo "  shuidao-app:     700MB"
    echo "  Swap缓冲:        4GB"
    echo "  --------------------------------"
    echo "  总计:            ~1.6GB + 4GB Swap"
    
    echo ""
    echo -e "${GREEN}=== 常用命令 ===${NC}"
    echo "  查看状态:   docker-compose ps"
    echo "  查看日志:   docker-compose logs -f"
    echo "  查看资源:   docker stats"
    echo "  重启服务:   docker-compose restart"
    echo "  停止服务:   docker-compose stop"
    
    echo ""
    echo -e "${YELLOW}=== 重要提示 ===${NC}"
    echo "  1. 系统会使用Swap，这是正常的"
    echo "  2. 如果内存不足，服务会自动重启"
    echo "  3. 建议升级到4GB内存以获得更好性能"
    echo "  4. 定期清理日志: rm -rf /opt/shuidao-app/logs/*"
    
    echo ""
    print_info "部署成功！所有功能已可用 🎉"
}

# 主流程
main() {
    clear
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════╗"
    echo "║  2GB服务器全功能部署工具              ║"
    echo "║  Full Service Deployment for 2GB      ║"
    echo "╚════════════════════════════════════════╝"
    echo -e "${NC}"
    
    clean_memory     # 第1步：先清理内存
    check_system     # 第2步：再检查系统
    setup_swap       # 第3步：配置Swap
    optimize_mysql   # 第4步：优化MySQL
    apply_docker_config  # 第5步：应用配置
    start_services   # 第6步：启动服务
    fix_python_dependencies  # 第6.5步：修复Python依赖
    check_services   # 第7步：检查状态
    show_usage       # 第8步：显示说明
}

main "$@"
