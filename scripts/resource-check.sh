#!/usr/bin/env bash
# =============================================================================
# 集群资源使用率检查脚本
# 用法: ./resource-check.sh [namespace]
#       ./resource-check.sh            # 查看集群整体
#       ./resource-check.sh default    # 查看指定命名空间
# 依赖: metrics-server
# =============================================================================
set -euo pipefail

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
separator() { echo "════════════════════════════════════════════════"; }

# 检查 metrics-server
check_metrics() {
    if ! kubectl top nodes &>/dev/null; then
        warn "metrics-server 未安装或未就绪，部分功能不可用"
        echo "  安装: kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml"
        return 1
    fi
    return 0
}

# 节点资源概览
node_overview() {
    info "🖥️  节点资源概览"
    separator

    echo -e "${CYAN}节点状态:${NC}"
    kubectl get nodes -o custom-columns=\
'NAME:.metadata.name,STATUS:.status.conditions[-1].type,VERSION:.status.nodeInfo.kubeletVersion,OS:.status.nodeInfo.osImage' \
    2>/dev/null
    echo ""

    if check_metrics; then
        echo -e "${CYAN}节点资源使用:${NC}"
        kubectl top nodes 2>/dev/null
        echo ""
    fi

    # 节点容量与已分配资源
    echo -e "${CYAN}节点资源分配情况:${NC}"
    for NODE in $(kubectl get nodes --no-headers -o custom-columns=NAME:.metadata.name 2>/dev/null); do
        echo -e "\n  ${YELLOW}$NODE${NC}"
        kubectl describe node "$NODE" 2>/dev/null | awk '/Allocated resources:/,/Events:/' | head -12 | sed 's/^/    /'
    done
}

# Pod 资源使用
pod_resources() {
    local NS_FLAG=""
    local NS_LABEL="所有命名空间"

    if [ -n "${1:-}" ]; then
        NS_FLAG="-n $1"
        NS_LABEL="命名空间: $1"
    else
        NS_FLAG="-A"
    fi

    separator
    info "📊 Pod 资源使用 ($NS_LABEL)"

    if check_metrics; then
        echo -e "\n${CYAN}CPU 使用 Top 10:${NC}"
        kubectl top pods $NS_FLAG --sort-by=cpu --no-headers 2>/dev/null | head -10

        echo -e "\n${CYAN}内存使用 Top 10:${NC}"
        kubectl top pods $NS_FLAG --sort-by=memory --no-headers 2>/dev/null | head -10
    fi
}

# 资源配额使用情况
quota_check() {
    separator
    info "📋 ResourceQuota 使用情况"

    QUOTAS=$(kubectl get resourcequota -A --no-headers 2>/dev/null || true)
    if [ -z "$QUOTAS" ]; then
        info "未设置 ResourceQuota"
        return
    fi

    kubectl get resourcequota -A 2>/dev/null
}

# Pod 统计
pod_summary() {
    separator
    info "📈 Pod 状态统计"

    echo -e "${CYAN}按状态统计:${NC}"
    kubectl get pods -A --no-headers 2>/dev/null | awk '{print $4}' | sort | uniq -c | sort -rn | sed 's/^/  /'

    echo ""
    echo -e "${CYAN}按命名空间统计:${NC}"
    kubectl get pods -A --no-headers 2>/dev/null | awk '{print $1}' | sort | uniq -c | sort -rn | sed 's/^/  /'
}

# 主逻辑
echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║         K8s 集群资源使用率检查               ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

node_overview
pod_resources "${1:-}"
pod_summary
quota_check

separator
ok "检查完成"
