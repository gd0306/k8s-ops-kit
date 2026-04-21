# 存储问题排查

## 1. PVC 一直 Pending

```bash
# 查看 PVC 状态和事件
kubectl describe pvc <name>

# 查看可用 StorageClass
kubectl get storageclass

# 查看 PV
kubectl get pv
```

**常见原因**：
| 原因 | 解决方案 |
|------|---------|
| 没有可用 PV 且无动态供给 | 创建 PV 或配置 StorageClass |
| StorageClass 不存在 | `kubectl get sc` 确认，创建或修正名称 |
| 容量不匹配 | PV 容量必须 >= PVC 请求 |
| accessModes 不匹配 | 确认 PV 和 PVC 的 accessModes 一致 |
| Provisioner 异常 | 检查存储供应商（如 CSI 驱动）Pod 状态 |

## 2. Pod 挂载 Volume 失败

```bash
# 查看 Pod 事件
kubectl describe pod <name> | grep -A10 "Events"

# 常见错误：
# - "Unable to attach or mount volumes"
# - "FailedMount"
# - "MountVolume.SetUp failed"
```

**排查方向**：
- 检查 PVC 是否已 Bound
- 检查节点是否能访问存储后端
- 多节点环境下检查 accessModes（RWO 只能单节点挂载）
- 检查 CSI 驱动 Pod 是否正常

## 3. 权限问题（Permission Denied）

```bash
# 容器内文件权限
kubectl exec <pod> -- ls -la /data

# 检查 securityContext
kubectl get pod <pod> -o jsonpath='{.spec.securityContext}'
kubectl get pod <pod> -o jsonpath='{.spec.containers[0].securityContext}'
```

**解决方案**：
```yaml
# 在 Pod spec 中设置
spec:
  securityContext:
    fsGroup: 1000        # Volume 文件组
  containers:
    - securityContext:
        runAsUser: 1000  # 容器运行用户
```

或使用 initContainer 修改权限：
```yaml
initContainers:
  - name: fix-permissions
    image: busybox
    command: ["sh", "-c", "chown -R 1000:1000 /data"]
    volumeMounts:
      - name: data
        mountPath: /data
```

## 4. 磁盘空间不足

```bash
# 在 Pod 内检查
kubectl exec <pod> -- df -h

# 在节点上检查
kubectl debug node/<node> -it --image=ubuntu -- df -h

# 查看 PV 容量
kubectl get pv
```

## 5. PV 无法删除（卡在 Terminating）

```bash
# 检查 PV 回收策略
kubectl get pv <name> -o jsonpath='{.spec.persistentVolumeReclaimPolicy}'

# 检查是否有 finalizer
kubectl get pv <name> -o jsonpath='{.metadata.finalizers}'

# 移除 finalizer（谨慎操作）
kubectl patch pv <name> -p '{"metadata":{"finalizers":null}}'
```
