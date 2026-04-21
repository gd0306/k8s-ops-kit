# Pod 常见问题排查

## 🔴 CrashLoopBackOff

**含义**：容器启动后立即崩溃，Kubernetes 不断重启。

**排查步骤**：
```bash
# 1. 查看日志（最关键）
kubectl logs <pod> --previous    # 上次崩溃的日志
kubectl logs <pod> --tail=50

# 2. 查看退出码
kubectl get pod <pod> -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}'
# 退出码含义:
#   0   - 正常退出（检查启动命令是否正确）
#   1   - 应用错误
#   137  - OOM 或 SIGKILL（内存不足）
#   139  - 段错误
#   143  - SIGTERM（优雅关闭）

# 3. 查看事件
kubectl describe pod <pod>
```

**常见原因和解决**：
| 原因 | 解决方案 |
|------|---------|
| 应用启动失败 | 查看日志，修复应用错误 |
| 配置文件缺失 | 检查 ConfigMap/Secret 是否正确挂载 |
| 内存不足 (exit 137) | 增加 `resources.limits.memory` |
| 命令/参数错误 | 检查 `command` 和 `args` 字段 |
| 依赖服务未就绪 | 添加 initContainer 等待依赖 |

---

## 🔴 ImagePullBackOff / ErrImagePull

**含义**：无法拉取容器镜像。

```bash
# 查看具体错误
kubectl describe pod <pod> | grep -A5 "Events"
```

**常见原因和解决**：
| 原因 | 解决方案 |
|------|---------|
| 镜像名称/Tag 错误 | 检查 `image` 字段拼写 |
| 私有仓库未认证 | 创建 `imagePullSecrets` |
| 网络不通 | 检查节点到镜像仓库的网络连通性 |
| 镜像不存在 | 确认镜像已推送到仓库 |

```bash
# 创建镜像拉取密钥
kubectl create secret docker-registry regcred \
  --docker-server=<registry> \
  --docker-username=<user> \
  --docker-password=<pass>

# 在 Pod spec 中引用
# spec:
#   imagePullSecrets:
#     - name: regcred
```

---

## 🟡 Pending

**含义**：Pod 无法被调度到任何节点。

```bash
# 查看调度失败原因
kubectl describe pod <pod> | grep -A10 "Events"
```

**常见原因和解决**：
| 原因 | 解决方案 |
|------|---------|
| 资源不足 | `kubectl describe nodes` 查看可用资源，扩容或调整 requests |
| nodeSelector 无匹配节点 | 检查节点标签 `kubectl get nodes --show-labels` |
| PVC 未绑定 | `kubectl get pvc` 检查 PVC 状态 |
| 污点不容忍 | 添加 `tolerations` 或移除节点污点 |
| Pod 亲和性无法满足 | 调整 affinity 规则 |

---

## 🟡 OOMKilled

**含义**：容器内存超过限制被系统杀死。

```bash
# 确认 OOM
kubectl get pod <pod> -o jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}'
# 输出: OOMKilled

# 查看当前内存限制
kubectl get pod <pod> -o jsonpath='{.spec.containers[0].resources.limits.memory}'

# 查看实际内存使用
kubectl top pod <pod>
```

**解决方案**：
1. 增加内存限制 `resources.limits.memory`
2. 优化应用内存使用
3. 检查是否有内存泄漏

---

## 🟡 CreateContainerConfigError

**含义**：容器配置有误，通常与 ConfigMap 或 Secret 相关。

```bash
kubectl describe pod <pod> | grep -A5 "Warning"
```

**常见原因**：
- 引用的 ConfigMap 不存在
- 引用的 Secret 不存在
- ConfigMap/Secret 中缺少指定的 key

---

## 🟡 Init:Error / Init:CrashLoopBackOff

**含义**：InitContainer 执行失败。

```bash
# 查看 init 容器日志
kubectl logs <pod> -c <init-container-name>

# 查看 init 容器状态
kubectl describe pod <pod> | grep -A20 "Init Containers"
```

---

## 🟢 Terminating（卡住）

**含义**：Pod 删除后一直处于 Terminating 状态。

```bash
# 查看是否有 finalizer
kubectl get pod <pod> -o jsonpath='{.metadata.finalizers}'

# 强制删除
kubectl delete pod <pod> --grace-period=0 --force

# 如果是 namespace 级别卡住
kubectl get ns <ns> -o json | jq '.spec.finalizers = []' | kubectl replace --raw "/api/v1/namespaces/<ns>/finalize" -f -
```
