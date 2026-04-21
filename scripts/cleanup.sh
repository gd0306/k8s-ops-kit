#!/usr/bin/env bash
# =============================================================================
# 集群资源清理脚本
# 用法: ./cleanup.sh [选项]
#   无参数        交互式选择清理项
#   --all         执行所有清理
#   --evicted     清理 Evicted Pod
#   --completed   清理 Completed Pod
#   --failed      清理 Failed Pod
#   --dry-run     仅预览，不执行删除
# =============================================================================
set -euo pipefail

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

DRY_RUN=false

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }

do_delete() {
    if $DRY_RUN; then
        echo -e "  ${YELLOW}[DRY-RUN]${NC} 将删除: $*"
    else
        kubectl delete "$@" 2>/dev/null && ok "已删除" || warn "删除失败或无资源"
    fi
}

# 清理 Evicted Pod
cleanup_evicted() {
    info "🧹 清理 Evicted Pod..."
    local PODS
    PODS=$(kubectl get pods -A --field-selector=status.phase=Failed --no-headers 2>/dev/null | grep -i evicted || true)
    COUNT=$(echo "$PODS" | grep -c . 2>/dev/null || echo 0)

    if [ "$COUNT" -eq 0 ] || [ -z "$PODS" ]; then
        ok "没有 Evicted Pod"
        return
    fi

    info "发现 $COUNT 个 Evicted Pod"
    echo "$PODS" | while read -r line; do
        NS=$(echo "$line" | awk '{print $1}')
        POD=$(echo "$line" | awk '{print $2}')
        do_delete pod "$POD" -n "$NS"
    done
}

# 清理 Completed Pod
cleanup_completed() {
    info "🧹 清理 Completed Pod..."
    local PODS
    PODS=$(kubectl get pods -A --field-selector=status.phase=Succeeded --no-headers 2>/dev/null || true)
    COUNT=$(echo "$PODS" | grep -c . 2>/dev/null || echo 0)

    if [ "$COUNT" -eq 0 ] || [ -z "$PODS" ]; then
        ok "没有 Completed Pod"
        return
    fi

    info "发现 $COUNT 个 Completed Pod"
    echo "$PODS" | while read -r line; do
        NS=$(echo "$line" | awk '{print $1}')
        POD=$(echo "$line" | awk '{print $2}')
        do_delete pod "$POD" -n "$NS"
    done
}

# 清理 Failed Pod
cleanup_failed() {
    info "🧹 清理 Failed Pod..."
    local PODS
    PODS=$(kubectl get pods -A --field-selector=status.phase=Failed --no-headers 2>/dev/null || true)
    COUNT=$(echo "$PODS" | grep -c . 2>/dev/null || echo 0)

    if [ "$COUNT" -eq 0 ] || [ -z "$PODS" ]; then
        ok "没有 Failed Pod"
        return
    fi

    info "发现 $COUNT 个 Failed Pod"
    echo "$PODS" | while read -r line; do
        NS=$(echo "$line" | awk '{print $1}')
        POD=$(echo "$line" | awk '{print $2}')
        do_delete pod "$POD" -n "$NS"
    done
}

# 清理未使用的 ConfigMap（不被任何 Pod 引用的）
cleanup_orphan_configmaps() {
    info "🧹 扫描可能未使用的 ConfigMap（仅展示，不自动删除）..."
    for NS in $(kubectl get ns --no-headers -o custom-columns=NAME:.metadata.name 2>/dev/null); do
        USED_CMS=$(kubectl get pods -n "$NS" -o jsonpath='{range .items[*]}{range .spec.volumes[*]}{.configMap.name}{"\n"}{end}{range .spec.containers[*]}{range .envFrom[*]}{.configMapRef.name}{"\n"}{end}{end}{end}' 2>/dev/null | sort -u)
        ALL_CMS=$(kubectl get configmaps -n "$NS" --no-headers -o custom-columns=NAME:.metadata.name 2>/dev/null | grep -v "^kube-" || true)

        for CM in $ALL_CMS; do
            if ! echo "$USED_CMS" | grep -q "^${CM}$"; then
                echo -e "  ${YELLOW}可能未使用:${NC} $NS/$CM"
            fi
        done
    done
}

# 交互式菜单
interactive_menu() {
    echo "=============================="
    echo "  K8s 资源清理工具"
    echo "=============================="
    echo "  1) 清理 Evicted Pod"
    echo "  2) 清理 Completed Pod"
    echo "  3) 清理 Failed Pod"
    echo "  4) 扫描未使用的 ConfigMap"
    echo "  5) 全部执行"
    echo "  0) 退出"
    echo "=============================="
    read -rp "请选择 [0-5]: " choice

    case $choice in
        1) cleanup_evicted ;;
        2) cleanup_completed ;;
        3) cleanup_failed ;;
        4) cleanup_orphan_configmaps ;;
        5) cleanup_evicted; cleanup_completed; cleanup_failed; cleanup_orphan_configmaps ;;
        0) exit 0 ;;
        *) warn "无效选择" ;;
    esac
}

# 参数解析
case "${1:-}" in
    --dry-run)
        DRY_RUN=true
        info "DRY-RUN 模式，不会实际删除任何资源"
        shift
        case "${1:-}" in
            --all) cleanup_evicted; cleanup_completed; cleanup_failed ;;
            *) interactive_menu ;;
        esac
        ;;
    --all)      cleanup_evicted; cleanup_completed; cleanup_failed ;;
    --evicted)  cleanup_evicted ;;
    --completed) cleanup_completed ;;
    --failed)   cleanup_failed ;;
    "")         interactive_menu ;;
    *)
        echo "用法: $0 [--all|--evicted|--completed|--failed|--dry-run]"
        exit 1
        ;;
esac
