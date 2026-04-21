# 网络问题排查

## 🔍 排查思路（从内到外）

```
Pod 内部 → Pod 间 → Service → Ingress → 外部访问
```

## 1. Service 无法访问

**排查清单**：
```bash
# ① 确认 Service 存在且配置正确
kubectl get svc <name> -o wide

# ② 确认 Endpoints 不为空
kubectl get endpoints <name>
# 如果为空 → selector 未匹配到任何 Pod

# ③ 确认 selector 与 Pod label 匹配
kubectl get svc <name> -o jsonpath='{.spec.selector}'
kubectl get pods -l <key>=<value>

# ④ 确认目标 Pod 是 Running + Ready
kubectl get pods -l <key>=<value>

# ⑤ 确认端口映射正确
# Service port → targetPort → 容器 containerPort
kubectl get svc <name> -o jsonpath='{.spec.ports}'
kubectl get pod <pod> -o jsonpath='{.spec.containers[0].ports}'

# ⑥ 从另一个 Pod 测试访问
kubectl run test --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- http://<svc-name>:<port>
```

## 2. DNS 解析失败

```bash
# 测试 DNS
kubectl run dns-test --rm -it --image=busybox:1.36 --restart=Never -- nslookup kubernetes.default

# 检查 CoreDNS 状态
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns --tail=30

# 检查 Pod 的 DNS 配置
kubectl exec <pod> -- cat /etc/resolv.conf
# 应该包含:
#   nameserver <coredns-clusterip>
#   search <ns>.svc.cluster.local svc.cluster.local cluster.local

# 检查 CoreDNS 配置
kubectl get configmap coredns -n kube-system -o yaml
```

**常见原因**：
- CoreDNS Pod 未运行
- 节点 DNS 配置问题（`/etc/resolv.conf` 循环引用）
- CoreDNS 配置错误

## 3. Pod 间网络不通

```bash
# 获取两个 Pod 的 IP
kubectl get pod <pod-a> -o wide
kubectl get pod <pod-b> -o wide

# 从 Pod A ping Pod B
kubectl exec <pod-a> -- ping -c 3 <pod-b-ip>

# 检查是否有 NetworkPolicy 阻止
kubectl get networkpolicy -A

# 使用 netshoot 进行详细排查
kubectl run netshoot --rm -it --image=nicolaka/netshoot -- /bin/bash
# 在 netshoot 里：
#   curl -v <target-ip>:<port>
#   traceroute <target-ip>
#   tcpdump -i eth0 host <target-ip>
```

**排查方向**：
| 现象 | 可能原因 |
|------|---------|
| 同节点 Pod 互通，跨节点不通 | CNI 插件问题、节点间网络不通 |
| 所有 Pod 网络不通 | CNI 插件未安装或崩溃 |
| 特定 Pod 不通 | NetworkPolicy 限制 |

## 4. Ingress 无法访问

```bash
# ① 检查 Ingress 配置
kubectl describe ingress <name>

# ② 检查 Ingress Controller 是否运行
kubectl get pods -n ingress-nginx

# ③ 检查 Ingress Controller 日志
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx --tail=50

# ④ 检查 Ingress Controller Service（获取外部 IP）
kubectl get svc -n ingress-nginx

# ⑤ 直接访问后端 Service（绕过 Ingress）
kubectl port-forward svc/<backend-svc> 8080:80
curl http://localhost:8080

# ⑥ 检查 TLS 证书
kubectl get secret <tls-secret> -o jsonpath='{.data.tls\.crt}' | base64 -d | openssl x509 -text -noout
```

## 5. NodePort 无法访问

```bash
# 确认 Service 类型和端口
kubectl get svc <name> -o wide

# 确认节点防火墙是否放通端口 (30000-32767)
# 云环境检查安全组规则

# 在节点本机测试
curl http://localhost:<nodePort>

# 确认 kube-proxy 运行正常
kubectl get pods -n kube-system -l k8s-app=kube-proxy
kubectl logs -n kube-system -l k8s-app=kube-proxy --tail=20
```

## 6. 常用网络诊断工具镜像

| 镜像 | 用途 |
|------|------|
| `nicolaka/netshoot` | 全能网络工具箱 |
| `busybox:1.36` | 轻量级，基础命令 |
| `curlimages/curl` | curl 专用 |
| `infoblox/dnstools` | DNS 工具 |
