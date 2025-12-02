#!/bin/bash

# 服务管理脚本 - 交互式管理Docker Compose服务
# 用于在已部署环境中快速管理各个服务

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_info() { echo -e "${GREEN}[✓]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[!]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_title() { echo -e "\n${CYAN}========================================${NC}"; echo -e "${CYAN}$1${NC}"; echo -e "${CYAN}========================================${NC}"; }

# 检查是否在正确目录
check_directory() {
    if [ ! -f "docker-compose.yml" ]; then
        print_error "错误：未找到 docker-compose.yml"
        print_error "请在 /opt/shuidao-app 目录下运行此脚本"
        exit 1
    fi
}

# 显示所有服务状态
show_services_status() {
    print_title "服务状态"
    docker-compose ps
    echo ""
    
    # 显示资源使用情况
    print_title "资源使用情况"
    docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}" $(docker-compose ps -q) 2>/dev/null || echo "无运行中的容器"
    echo ""
}

# 启动服务
start_service() {
    local service=$1
    if [ -z "$service" ]; then
        print_info "启动所有服务..."
        docker-compose up -d
    else
        print_info "启动服务: $service"
        docker-compose up -d "$service"
    fi
    sleep 3
    docker-compose ps
}

# 停止服务
stop_service() {
    local service=$1
    if [ -z "$service" ]; then
        print_warn "停止所有服务..."
        docker-compose stop
    else
        print_info "停止服务: $service"
        docker-compose stop "$service"
    fi
    sleep 2
    docker-compose ps
}

# 重启服务
restart_service() {
    local service=$1
    if [ -z "$service" ]; then
        print_warn "重启所有服务..."
        docker-compose restart
    else
        print_info "重启服务: $service"
        docker-compose restart "$service"
    fi
    sleep 3
    docker-compose ps
}

# 重新构建并启动服务
rebuild_service() {
    local service=$1
    if [ -z "$service" ]; then
        print_warn "重新构建所有服务..."
        read -p "确认要重新构建所有服务吗？(y/n): " confirm
        if [ "$confirm" != "y" ]; then
            print_info "已取消"
            return
        fi
        docker-compose build --no-cache
        docker-compose up -d
    else
        print_info "重新构建服务: $service"
        docker-compose build --no-cache "$service"
        docker-compose up -d "$service"
    fi
    sleep 3
    docker-compose ps
}

# 查看服务日志
view_logs() {
    local service=$1
    local lines=${2:-100}
    
    if [ -z "$service" ]; then
        print_info "查看所有服务日志（最近${lines}行）..."
        docker-compose logs --tail="$lines"
    else
        print_info "查看服务日志: $service（最近${lines}行）"
        docker-compose logs --tail="$lines" "$service"
    fi
}

# 实时跟踪日志
follow_logs() {
    local service=$1
    
    if [ -z "$service" ]; then
        print_info "实时跟踪所有服务日志（Ctrl+C 退出）..."
        docker-compose logs -f
    else
        print_info "实时跟踪服务日志: $service（Ctrl+C 退出）"
        docker-compose logs -f "$service"
    fi
}

# 交互式日志查看菜单
interactive_logs_menu() {
    while true; do
        clear
        print_title "📋 实时日志查看"
        
        echo ""
        echo -e "${CYAN}选择要查看日志的服务：${NC}"
        echo "  1. shuidao-app     - 主应用服务（Spring Boot + Python）"
        echo "  2. tool-mcp        - MCP工具服务"
        echo "  3. postgres        - PostgreSQL数据库"
        echo "  4. redis           - Redis缓存"
        echo "  5. minio           - MinIO对象存储"
        echo "  6. 所有服务        - 查看所有服务日志"
        echo ""
        echo -e "${YELLOW}  7. 查看最近日志（不跟踪）${NC}"
        echo "  0. 返回主菜单"
        echo ""
        
        read -p "请选择 (0-7): " log_choice
        
        case $log_choice in
            1)
                print_info "正在实时显示 shuidao-app 日志..."
                echo -e "${YELLOW}按 Ctrl+C 退出日志查看${NC}"
                sleep 2
                docker-compose logs -f --tail=50 shuidao-app
                ;;
            2)
                print_info "正在实时显示 tool-mcp 日志..."
                echo -e "${YELLOW}按 Ctrl+C 退出日志查看${NC}"
                sleep 2
                docker-compose logs -f --tail=50 tool-mcp
                ;;
            3)
                print_info "正在实时显示 postgres 日志..."
                echo -e "${YELLOW}按 Ctrl+C 退出日志查看${NC}"
                sleep 2
                docker-compose logs -f --tail=50 postgres
                ;;
            4)
                print_info "正在实时显示 redis 日志..."
                echo -e "${YELLOW}按 Ctrl+C 退出日志查看${NC}"
                sleep 2
                docker-compose logs -f --tail=50 redis
                ;;
            5)
                print_info "正在实时显示 minio 日志..."
                echo -e "${YELLOW}按 Ctrl+C 退出日志查看${NC}"
                sleep 2
                docker-compose logs -f --tail=50 minio
                ;;
            6)
                print_info "正在实时显示所有服务日志..."
                echo -e "${YELLOW}按 Ctrl+C 退出日志查看${NC}"
                sleep 2
                docker-compose logs -f --tail=30
                ;;
            7)
                # 查看最近日志（不跟踪）
                clear
                print_title "📋 查看最近日志"
                echo ""
                echo "选择服务："
                echo "  1. shuidao-app"
                echo "  2. tool-mcp"
                echo "  3. postgres"
                echo "  4. redis"
                echo "  5. minio"
                echo "  6. 所有服务"
                echo ""
                read -p "请选择 (1-6): " service_choice
                read -p "显示行数（默认100）: " lines
                lines=${lines:-100}
                
                case $service_choice in
                    1) docker-compose logs --tail="$lines" shuidao-app | less -R ;;
                    2) docker-compose logs --tail="$lines" tool-mcp | less -R ;;
                    3) docker-compose logs --tail="$lines" postgres | less -R ;;
                    4) docker-compose logs --tail="$lines" redis | less -R ;;
                    5) docker-compose logs --tail="$lines" minio | less -R ;;
                    6) docker-compose logs --tail="$lines" | less -R ;;
                    *) print_error "无效选择" ;;
                esac
                ;;
            0)
                return
                ;;
            *)
                print_error "无效选择"
                sleep 2
                ;;
        esac
        
        # 按Ctrl+C后显示提示
        echo ""
        read -p "按回车键继续..."
    done
}

# 进入容器Shell
enter_container() {
    local service=$1
    
    if [ -z "$service" ]; then
        print_error "请指定服务名称"
        return
    fi
    
    print_info "进入容器: $service"
    docker-compose exec "$service" /bin/bash || docker-compose exec "$service" /bin/sh
}

# 清理停止的容器
cleanup() {
    print_title "清理停止的容器和未使用的资源"
    
    read -p "确认要清理吗？(y/n): " confirm
    if [ "$confirm" != "y" ]; then
        print_info "已取消"
        return
    fi
    
    print_info "停止所有服务..."
    docker-compose down
    
    print_info "清理Docker资源..."
    docker system prune -f
    
    print_info "✓ 清理完成"
}

# 显示服务列表
show_service_list() {
    echo ""
    echo -e "${CYAN}可用服务列表：${NC}"
    echo "  1. shuidao-app     - 主应用服务 (Spring Boot + Python)"
    echo "  2. tool-mcp        - MCP工具服务"
    echo "  3. postgres        - PostgreSQL数据库"
    echo "  4. redis           - Redis缓存"
    echo "  5. minio           - MinIO对象存储"
    echo ""
    echo -e "${YELLOW}提示：可输入数字编号或服务名称${NC}"
    echo ""
}

# 将数字或名称转换为服务名称
convert_to_service_name() {
    local input=$1
    
    case $input in
        1|shuidao-app)
            echo "shuidao-app"
            ;;
        2|tool-mcp)
            echo "tool-mcp"
            ;;
        3|postgres)
            echo "postgres"
            ;;
        4|redis)
            echo "redis"
            ;;
        5|minio)
            echo "minio"
            ;;
        "")
            echo ""
            ;;
        *)
            echo "$input"
            ;;
    esac
}

# 快速操作菜单
quick_actions() {
    print_title "快速操作"
    echo "1. 重启主应用 (shuidao-app)"
    echo "2. 查看主应用日志"
    echo "3. 重新构建主应用"
    echo "4. 进入主应用容器"
    echo "5. 查看所有服务状态"
    echo "6. 返回主菜单"
    echo ""
    read -p "请选择操作 (1-6): " choice
    
    case $choice in
        1)
            restart_service "shuidao-app"
            ;;
        2)
            view_logs "shuidao-app" 50
            ;;
        3)
            rebuild_service "shuidao-app"
            ;;
        4)
            enter_container "shuidao-app"
            ;;
        5)
            show_services_status
            ;;
        6)
            return
            ;;
        *)
            print_error "无效选择"
            ;;
    esac
    
    echo ""
    read -p "按回车键继续..."
}

# 主菜单
main_menu() {
    clear
    print_title "🚀 水稻检测服务管理工具"
    
    show_services_status
    
    echo ""
    echo -e "${CYAN}主菜单：${NC}"
    echo "  1. 启动服务"
    echo "  2. 停止服务"
    echo "  3. 重启服务"
    echo "  4. 重新构建服务"
    echo "  5. 查看日志"
    echo -e "  ${GREEN}6. 📋 实时日志查看（推荐）${NC}"
    echo "  7. 进入容器Shell"
    echo "  8. 快速操作"
    echo "  9. 清理资源"
    echo "  0. 退出"
    echo ""
    read -p "请选择操作 (0-9): " choice
    
    case $choice in
        1)
            show_service_list
            read -p "请输入编号或服务名称（留空表示所有服务）: " service_input
            service=$(convert_to_service_name "$service_input")
            start_service "$service"
            ;;
        2)
            show_service_list
            read -p "请输入编号或服务名称（留空表示所有服务）: " service_input
            service=$(convert_to_service_name "$service_input")
            stop_service "$service"
            ;;
        3)
            show_service_list
            read -p "请输入编号或服务名称（留空表示所有服务）: " service_input
            service=$(convert_to_service_name "$service_input")
            restart_service "$service"
            ;;
        4)
            show_service_list
            read -p "请输入编号或服务名称（留空表示所有服务）: " service_input
            service=$(convert_to_service_name "$service_input")
            rebuild_service "$service"
            ;;
        5)
            show_service_list
            read -p "请输入编号或服务名称（留空表示所有服务）: " service_input
            service=$(convert_to_service_name "$service_input")
            read -p "显示行数（默认100）: " lines
            view_logs "$service" "${lines:-100}"
            ;;
        6)
            interactive_logs_menu
            ;;
        7)
            show_service_list
            read -p "请输入编号或服务名称: " service_input
            service=$(convert_to_service_name "$service_input")
            enter_container "$service"
            ;;
        8)
            quick_actions
            ;;
        9)
            cleanup
            ;;
        0)
            print_info "退出管理工具"
            exit 0
            ;;
        *)
            print_error "无效选择"
            ;;
    esac
    
    echo ""
    read -p "按回车键返回主菜单..."
    main_menu
}

# 脚本入口
main() {
    cd /opt/shuidao-app 2>/dev/null || {
        print_error "无法切换到 /opt/shuidao-app 目录"
        print_info "当前目录: $(pwd)"
        read -p "是否在当前目录继续？(y/n): " confirm
        if [ "$confirm" != "y" ]; then
            exit 1
        fi
    }
    
    check_directory
    main_menu
}

# 如果带参数，则执行对应操作（支持命令行模式）
if [ $# -gt 0 ]; then
    check_directory
    
    case $1 in
        status)
            show_services_status
            ;;
        start)
            start_service "$2"
            ;;
        stop)
            stop_service "$2"
            ;;
        restart)
            restart_service "$2"
            ;;
        rebuild)
            rebuild_service "$2"
            ;;
        logs)
            view_logs "$2" "${3:-100}"
            ;;
        follow)
            follow_logs "$2"
            ;;
        tail)
            # 实时跟踪日志（别名）
            follow_logs "$2"
            ;;
        shell)
            enter_container "$2"
            ;;
        *)
            echo "用法: $0 {status|start|stop|restart|rebuild|logs|follow|tail|shell} [服务名] [行数]"
            echo ""
            echo "示例："
            echo "  $0 status                    # 查看所有服务状态"
            echo "  $0 restart shuidao-app       # 重启主应用"
            echo "  $0 logs shuidao-app 50       # 查看主应用最近50行日志"
            echo "  $0 follow shuidao-app        # 实时跟踪主应用日志"
            echo "  $0 tail shuidao-app          # 实时跟踪主应用日志（同follow）"
            echo "  $0 shell shuidao-app         # 进入主应用容器"
            echo "  $0 rebuild shuidao-app       # 重新构建主应用"
            echo ""
            echo "不带参数运行则进入交互式菜单模式（推荐）"
            exit 1
            ;;
    esac
else
    # 交互式模式
    main
fi
