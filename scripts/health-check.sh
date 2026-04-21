#!/usr/bin/env bash
# =============================================================================
# 集群健康检查脚本
# 用法: ./health-check.sh
# =============================================================================
set -euo pipefail

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
NC='\033[0m'

PASS=0
WARN=0
FAIL=0

check_pass() { echo -e "  ${GREEN}✅ PASS${NC} $*"; ((PASS++)); }
check_warn() { echo -e "  ${YELLOW}⚠️  WARN${NC} $*"; ((WARN++)); }
check_fail() { echo -e "  ${RED}❌ FAIL${NC} $*"; ((FAIL++)); }

separator() { echo "────────────────────────────────────────────────"; }

echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║           K8s 集群健康检查                    ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

# 1. API Server
echo -e "${CYAN}[1/8] API Server 连接${NC}"
if kubectl cluster-info &>/dev/null; then
    check_pass "API Server 可达"
else
    check_fail "API Server 不可达"
    echo "后续检查将跳过"
    exit 1
fi

# 2. 节点状态
separator
echo -e "${CYAN}[2/8] 节点状态${NC}"
NOT_READY=$(kubectl get nodes --no-headers 2>/dev/null | grep -v " Ready " || true)
TOTAL_NODES=$(kubectl get nodes --no-headers 2>/dev/null | wc -l | tr -d ' ')
READY_NODES=$(kubectl get nodes --no-headers 2>/dev/null | grep " Ready " | wc -l | tr -d ' ')

if [ -z "$NOT_READY" ]; then
    check_pass "所有节点 Ready ($READY_NODES/$TOTAL_NODES)"
else
    check_fail "存在 NotReady 节点 ($READY_NODES/$TOTAL_NODES Ready)"
    echo "$NOT_READY" | sed 's/^/         /'
fi

# 3. 系统组件
separator
echo -e "${CYAN}[3/8] 系统组件 (kube-system)${NC}"
SYSTEM_NOT_RUNNING=$(kubectl get pods -n kube-system --no-headers 2>/dev/null | grep -v -E 'Running|Completed' || true)
if [ -z "$SYSTEM_NOT_RUNNING" ]; then
    check_pass "kube-system 所有 Pod 正常"
else
    check_fail "kube-system 存在异常 Pod："
    echo "$SYSTEM_NOT_RUNNING" | sed 's/^/         /'
fi

# 4. CoreDNS
separator
echo -e "${CYAN}[4/8] CoreDNS${NC}"
DNS_PODS=$(kubectl get pods -n kube-system -l k8s-app=kube-dns --no-headers 2>/dev/null | grep Running | wc -l | tr -d ' ')
if [ "$DNS_PODS" -gt 0 ]; then
    check_pass "CoreDNS 运行中 ($DNS_PODS 副本)"
else
    check_fail "CoreDNS 未运行"
fi

# 5. 异常 Pod 统计
separator
echo -e "${CYAN}[5/8] Pod 异常统计${NC}"
PROBLEM_PODS=$(kubectl get pods -A --no-headers 2>/dev/null | grep -v -E 'Running|Completed|Succeeded' || true)
PROBLEM_COUNT=$(echo "$PROBLEM_PODS" | grep -c . 2>/dev/null || echo 0)

if [ "$PROBLEM_COUNT" -eq 0 ] || [ -z "$PROBLEM_PODS" ]; then
    check_pass "没有异常 Pod"
else
    check_warn "发现 $PROBLEM_COUNT 个异常 Pod"
    echo "$PROBLEM_PODS" | head -10 | sed 's/^/         /'
    [ "$PROBLEM_COUNT" -gt 10 ] && echo "         ... 还有 $((PROBLEM_COUNT - 10)) 个"
fi

# 6. 高重启 Pod
separator
echo -e "${CYAN}[6/8] 高重启次数 Pod (>5)${NC}"
HIGH_RESTART=$(kubectl get pods -A --no-headers 2>/dev/null | awk '$5 > 5 {print $0}' || true)
if [ -z "$HIGH_RESTART" ]; then
    check_pass "没有高重启 Pod"
else
    HR_COUNT=$(echo "$HIGH_RESTART" | wc -l | tr -d ' ')
    check_warn "发现 $HR_COUNT 个高重启 Pod"
    echo "$HIGH_RESTART" | head -5 | sed 's/^/         /'
fi

# 7. PVC 状态
separator
echo -e "${CYAN}[7/8] PVC 状态${NC}"
PENDING_PVC=$(kubectl get pvc -A --no-headers 2>/dev/null | grep -v Bound || true)
if [ -z "$PENDING_PVC" ]; then
    check_pass "所有 PVC 已绑定"
else
    PVC_COUNT=$(echo "$PENDING_PVC" | wc -l | tr -d ' ')
    check_warn "发现 $PVC_COUNT 个未绑定的 PVC"
    echo "$PENDING_PVC" | sed 's/^/         /'
fi

# 8. 证书到期检查（kubeadm 环境）
separator
echo -e "${CYAN}[8/8] 近期事件告警${NC}"
WARN_EVENTS=$(kubectl get events -A --field-selector type=Warning --sort-by='.lastTimestamp' --no-headers 2>/dev/null | tail -5 || true)
if [ -z "$WARN_EVENTS" ]; then
    check_pass "没有 Warning 事件"
else
    check_warn "最近的 Warning 事件："
    echo "$WARN_EVENTS" | sed 's/^/         /'
fi

# 汇总
separator
echo ""
echo "╔══════════════════════════════════════════════╗"
echo -e "║  检查完成: ${GREEN}✅ $PASS 通过${NC}  ${YELLOW}⚠️  $WARN 警告${NC}  ${RED}❌ $FAIL 失败${NC}  ║"
echo "╚══════════════════════════════════════════════╝"

[ "$FAIL" -gt 0 ] && exit 1 || exit 0
