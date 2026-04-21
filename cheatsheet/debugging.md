# 调试与排查命令速查

> 当出现问题时，这些命令是你的最佳帮手。

## 📌 Pod 调试

```bash
# 查看 Pod 事件（最常用的排查入口）
kubectl describe pod <pod-name> | tail -20

# 查看 Pod 状态详情
kubectl get pod <pod-name> -o jsonpath='{.status.conditions}' | jq .

# 查看容器重启原因
kubectl get pod <pod-name> -o jsonpath='{.status.containerStatuses[0].lastState}' | jq .

# 查看容器退出码
kubectl get pod <pod-name> -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}'

# 查看上次崩溃日志
kubectl logs <pod-name> --previous

# 临时调试容器（Ephemeral Container，K8s 1.23+）
kubectl debug -it <pod-name> --image=busybox --target=<container-name>

# 用调试 Pod 排查节点问题
kubectl debug node/<node-name> -it --image=ubuntu

# 复制 Pod 进行调试（不影响原 Pod）
kubectl debug <pod-name> -it --copy-to=debug-pod --container=debugger --image=busybox
```

## 📌 资源状态排查

```bash
# 查看所有非 Running 的 Pod
kubectl get pods -A --field-selector=status.phase!=Running

# 查看所有失败的 Pod
kubectl get pods -A | grep -E 'Error|CrashLoopBackOff|ImagePullBackOff|OOMKilled|Pending'

# 查看 Pod 资源使用情况（需安装 metrics-server）
kubectl top pods
kubectl top pods --sort-by=memory
kubectl top pods --sort-by=cpu

# 查看节点资源使用情况
kubectl top nodes

# 查看 Event（按时间排序）
kubectl get events --sort-by='.lastTimestamp'
kubectl get events -A --sort-by='.lastTimestamp' | tail -30

# 查看特定命名空间的 Event
kubectl get events -n <namespace> --sort-by='.lastTimestamp'
```

## 📌 网络调试

```bash
# 在 Pod 内部测试网络连通性
kubectl exec -it <pod-name> -- ping <target-ip>
kubectl exec -it <pod-name> -- curl -v <service-url>
kubectl exec -it <pod-name> -- nslookup <service-name>
kubectl exec -it <pod-name> -- wget -qO- <url>

# 创建临时调试 Pod
kubectl run debug --rm -it --image=nicolaka/netshoot -- /bin/bash

# 查看 Service 对应的 Endpoints
kubectl get endpoints <svc-name>

# 查看 Pod 的 DNS 解析配置
kubectl exec -it <pod-name> -- cat /etc/resolv.conf

# 检查 CoreDNS 是否正常
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns
```

## 📌 存储调试

```bash
# 查看 PVC 状态
kubectl get pvc -A
kubectl describe pvc <pvc-name>

# 查看 PV 状态
kubectl get pv
kubectl describe pv <pv-name>

# 查看 StorageClass
kubectl get storageclass

# 查看 Pod 挂载的 Volume
kubectl get pod <pod-name> -o jsonpath='{.spec.volumes}' | jq .
```

## 📌 RBAC 调试

```bash
# 检查某用户/SA 是否有某权限
kubectl auth can-i get pods --as=system:serviceaccount:<ns>:<sa-name>
kubectl auth can-i create deployments --as=<user>
kubectl auth can-i '*' '*'  # 检查是否为集群管理员

# 查看 SA 绑定的 Role
kubectl get rolebinding,clusterrolebinding -A -o wide | grep <sa-name>
```

## 📌 高级调试技巧

```bash
# 以 JSON 查看完整资源
kubectl get pod <pod-name> -o json | jq .

# 使用 JSONPath 提取特定字段
kubectl get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.phase}{"\n"}{end}'

# 自定义列输出
kubectl get pods -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,NODE:.spec.nodeName

# 查看资源的全部字段说明
kubectl explain pod.spec.containers
kubectl explain deployment.spec.strategy

# 对比两个资源的差异
diff <(kubectl get deploy a -o yaml) <(kubectl get deploy b -o yaml)

# 查看 API 请求详情（verbose 模式）
kubectl get pods -v=8
```
