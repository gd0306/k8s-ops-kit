#!/usr/bin/env bash
# =============================================================================
# 日志批量收集脚本
# 用法: ./collect-logs.sh <namespace> [label-selector] [output-dir]
#       ./collect-logs.sh default app=nginx
#       ./collect-logs.sh default app=nginx ./logs
# =============================================================================
set -euo pipefail

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()  { echo -e "${CYAN}[INFO]${NC} $*"; }
ok()    { echo -e "${GREEN}[OK]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }

NS="${1:?用法: $0 <namespace> [label-selector] [output-dir]}"
SELECTOR="${2:-}"
OUTPUT_DIR="${3:-./k8s-logs-$(date +%Y%m%d-%H%M%S)}"

mkdir -p "$OUTPUT_DIR"

# 获取 Pod 列表
if [ -n "$SELECTOR" ]; then
    PODS=$(kubectl get pods -n "$NS" -l "$SELECTOR" --no-headers -o custom-columns=NAME:.metadata.name 2>/dev/null)
    info "收集 $NS 命名空间中 label=$SELECTOR 的 Pod 日志"
else
    PODS=$(kubectl get pods -n "$NS" --no-headers -o custom-columns=NAME:.metadata.name 2>/dev/null)
    info "收集 $NS 命名空间中所有 Pod 的日志"
fi

if [ -z "$PODS" ]; then
    warn "未找到匹配的 Pod"
    exit 0
fi

POD_COUNT=$(echo "$PODS" | wc -l | tr -d ' ')
info "共 $POD_COUNT 个 Pod，输出目录: $OUTPUT_DIR"

echo "$PODS" | while read -r POD; do
    # 获取该 Pod 的所有容器
    CONTAINERS=$(kubectl get pod "$POD" -n "$NS" -o jsonpath='{range .spec.containers[*]}{.name}{"\n"}{end}' 2>/dev/null)

    for CONTAINER in $CONTAINERS; do
        LOG_FILE="$OUTPUT_DIR/${POD}_${CONTAINER}.log"
        info "收集 $POD/$CONTAINER -> $LOG_FILE"
        kubectl logs "$POD" -n "$NS" -c "$CONTAINER" --tail=1000 > "$LOG_FILE" 2>/dev/null || warn "  无法获取日志"

        # 尝试获取 previous 日志
        PREV_FILE="$OUTPUT_DIR/${POD}_${CONTAINER}_previous.log"
        kubectl logs "$POD" -n "$NS" -c "$CONTAINER" --previous --tail=500 > "$PREV_FILE" 2>/dev/null || rm -f "$PREV_FILE"
    done

    # 收集 describe 信息
    DESC_FILE="$OUTPUT_DIR/${POD}_describe.txt"
    kubectl describe pod "$POD" -n "$NS" > "$DESC_FILE" 2>/dev/null
done

# 收集 Events
info "收集命名空间事件..."
kubectl get events -n "$NS" --sort-by='.lastTimestamp' > "$OUTPUT_DIR/events.txt" 2>/dev/null

# 打包
ARCHIVE="${OUTPUT_DIR}.tar.gz"
tar -czf "$ARCHIVE" -C "$(dirname "$OUTPUT_DIR")" "$(basename "$OUTPUT_DIR")" 2>/dev/null

ok "日志收集完成！"
echo "  📁 目录: $OUTPUT_DIR"
echo "  📦 压缩包: $ARCHIVE"
