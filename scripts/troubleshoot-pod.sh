#!/usr/bin/env bash
# =============================================================================
# Pod 异常排查脚本
# 用法: ./troubleshoot-pod.sh [namespace] [pod-name]
#       ./troubleshoot-pod.sh                    # 扫描所有命名空间异常 Pod
#       ./troubleshoot-pod.sh default my-pod     # 排查指定 Pod
# =============================================================================
set -euo pipefail

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }

separator() { echo "────────────────────────────────────────────────"; }

# =============================================================================
# 模式 1：扫描所有命名空间中的异常 Pod
# =============================================================================
scan_all() {
    info "扫描所有命名空间中的异常 Pod..."
    separator

    # 非 Running/Succeeded 的 Pod
    PROBLEM_PODS=$(kubectl get pods -A --no-headers 2>/dev/null | \
        grep -v -E 'Running|Completed|Succeeded' || true)

    if [ -z "$PROBLEM_PODS" ]; then
        ok "所有 Pod 运行正常！"
        return
    fi

    echo -e "${RED}发现以下异常 Pod：${NC}"
    echo ""
    echo "$PROBLEM_PODS" | while read -r line; do
        NS=$(echo "$line" | awk '{print $1}')
        POD=$(echo "$line" | awk '{print $2}')
        STATUS=$(echo "$line" | awk '{print $4}')
        RESTARTS=$(echo "$line" | awk '{print $5}')

        echo -e "  ${YELLOW}$NS/$POD${NC} - 状态: ${RED}$STATUS${NC} - 重启: $RESTARTS"
    done

    echo ""
    info "提示: 使用 $0 <namespace> <pod-name> 对具体 Pod 进行详细排查"
}

# =============================================================================
# 模式 2：排查指定 Pod
# =============================================================================
diagnose_pod() {
    local NS=$1
    local POD=$2

    info "开始排查 Pod: $NS/$POD"
    separator

    # 1. 基本信息
    info "📋 Pod 基本信息"
    kubectl get pod "$POD" -n "$NS" -o wide 2>/dev/null || {
        error "Pod $NS/$POD 不存在"
        exit 1
    }
    echo ""

    # 2. Pod 状态
    STATUS=$(kubectl get pod "$POD" -n "$NS" -o jsonpath='{.status.phase}' 2>/dev/null)
    info "📊 Pod 状态: $STATUS"

    # 3. 容器状态
    info "📦 容器状态："
    kubectl get pod "$POD" -n "$NS" -o jsonpath='{range .status.containerStatuses[*]}  容器: {.name} | Ready: {.ready} | 重启次数: {.restartCount}{"\n"}{end}' 2>/dev/null
    echo ""

    # 4. 根据状态给出诊断
    case "$STATUS" in
        Pending)
            warn "Pod 处于 Pending 状态，常见原因："
            echo "  - 资源不足（CPU/内存）"
            echo "  - 没有满足条件的节点（nodeSelector/affinity）"
            echo "  - PVC 未绑定"
            echo ""
            info "查看调度事件："
            kubectl describe pod "$POD" -n "$NS" | grep -A 10 "Events:" || true
            ;;
        Failed)
            error "Pod 已失败"
            info "查看容器退出信息："
            kubectl get pod "$POD" -n "$NS" -o jsonpath='{range .status.containerStatuses[*]}  容器 {.name}: exitCode={.state.terminated.exitCode} reason={.state.terminated.reason}{"\n"}{end}' 2>/dev/null
            echo ""
            info "查看日志："
            kubectl logs "$POD" -n "$NS" --tail=20 2>/dev/null || warn "无法获取日志"
            ;;
        Running)
            # 检查是否有容器未就绪或频繁重启
            RESTARTS=$(kubectl get pod "$POD" -n "$NS" -o jsonpath='{.status.containerStatuses[0].restartCount}' 2>/dev/null)
            if [ "$RESTARTS" -gt 0 ]; then
                warn "容器已重启 $RESTARTS 次"
                info "查看上次崩溃日志："
                kubectl logs "$POD" -n "$NS" --previous --tail=30 2>/dev/null || warn "无上次日志"
            else
                ok "Pod 运行正常"
            fi
            ;;
        *)
            warn "Pod 状态: $STATUS"
            ;;
    esac

    separator

    # 5. 最近事件
    info "📜 最近事件："
    kubectl describe pod "$POD" -n "$NS" | awk '/Events:/,0' | tail -15

    separator

    # 6. 资源使用（如果 metrics-server 可用）
    info "📈 资源使用情况："
    kubectl top pod "$POD" -n "$NS" 2>/dev/null || warn "metrics-server 未安装，跳过资源使用查看"
}

# =============================================================================
# 主逻辑
# =============================================================================
if [ $# -eq 0 ]; then
    scan_all
elif [ $# -eq 2 ]; then
    diagnose_pod "$1" "$2"
else
    echo "用法:"
    echo "  $0                     # 扫描所有命名空间异常 Pod"
    echo "  $0 <namespace> <pod>   # 排查指定 Pod"
    exit 1
fi
