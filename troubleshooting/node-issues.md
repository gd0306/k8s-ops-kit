# 节点问题排查

## 1. 节点 NotReady

```bash
# 查看节点状态
kubectl get nodes
kubectl describe node <node-name>

# 关注 Conditions 部分
kubectl get node <node-name> -o jsonpath='{range .status.conditions[*]}{.type}={.status}{"\t"}{.message}{"\n"}{end}'
```

**常见原因**：
| Condition | 含义 | 排查方向 |
|-----------|------|---------|
| MemoryPressure=True | 内存不足 | 检查内存使用，驱逐 Pod |
| DiskPressure=True | 磁盘不足 | 清理磁盘，清理镜像 |
| PIDPressure=True | PID 耗尽 | 检查是否有进程泄漏 |
| Ready=False | kubelet 异常 | 检查 kubelet 日志 |
| NetworkUnavailable=True | 网络不可用 | 检查 CNI 插件 |

```bash
# 在节点上排查（需要 SSH 或 debug）
kubectl debug node/<node> -it --image=ubuntu

# 检查 kubelet 状态
systemctl status kubelet
journalctl -u kubelet --tail=50 --no-pager

# 检查 containerd/docker
systemctl status containerd
crictl ps
crictl pods

# 检查磁盘
df -h
du -sh /var/lib/kubelet
du -sh /var/lib/containerd

# 清理不用的镜像
crictl rmi --prune
```

## 2. 节点资源不足导致 Pod 被驱逐

```bash
# 查看被驱逐的 Pod
kubectl get pods -A --field-selector=status.phase=Failed | grep Evicted

# 查看节点资源分配
kubectl describe node <node> | grep -A20 "Allocated resources"

# 查看节点可分配资源
kubectl describe node <node> | grep -A5 "Capacity\|Allocatable"
```

**预防措施**：
- 设置合理的 `resources.requests` 和 `resources.limits`
- 配置 `ResourceQuota` 和 `LimitRange`
- 设置 `PodDisruptionBudget`

## 3. 节点污点与容忍

```bash
# 查看节点污点
kubectl describe node <node> | grep Taints

# 添加污点
kubectl taint nodes <node> key=value:NoSchedule

# 删除污点
kubectl taint nodes <node> key=value:NoSchedule-

# Master 节点默认污点（不调度普通 Pod）
# node-role.kubernetes.io/control-plane:NoSchedule
```

## 4. 节点维护

```bash
# 标记节点不可调度（不影响已运行 Pod）
kubectl cordon <node>

# 驱逐节点上的 Pod（维护前）
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data

# 恢复节点调度
kubectl uncordon <node>
```

## 5. kubelet 问题

```bash
# 常见 kubelet 问题日志关键字
journalctl -u kubelet --no-pager | grep -i -E 'error|fail|unable|timeout' | tail -20

# 检查 kubelet 配置
cat /var/lib/kubelet/config.yaml

# 重启 kubelet
systemctl restart kubelet
```
