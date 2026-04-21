# 网络相关命令速查

> K8s 网络排查专用命令集合。

## 📌 Service 与 Endpoint

```bash
# 查看 Service 详情
kubectl get svc -A -o wide
kubectl describe svc <name>

# 查看 Endpoints（Service 后端 Pod）
kubectl get endpoints <svc-name>
# 如果 Endpoints 为空，说明 Service selector 没有匹配到任何 Pod

# 验证 Service selector 是否正确
kubectl get svc <name> -o jsonpath='{.spec.selector}'
kubectl get pods -l <key>=<value>  # 用 selector 查一下是否有匹配 Pod
```

## 📌 DNS 排查

```bash
# 创建临时 Pod 测试 DNS
kubectl run dns-test --rm -it --image=busybox:1.36 --restart=Never -- nslookup kubernetes.default

# K8s 内部 DNS 格式
# Service:  <svc-name>.<namespace>.svc.cluster.local
# Pod:      <pod-ip-dashed>.<namespace>.pod.cluster.local

# 测试 Service DNS 解析
kubectl exec -it <pod-name> -- nslookup <svc-name>.<namespace>.svc.cluster.local

# 查看 CoreDNS 配置
kubectl get configmap coredns -n kube-system -o yaml

# 查看 CoreDNS 日志
kubectl logs -n kube-system -l k8s-app=kube-dns --tail=50
```

## 📌 Ingress 排查

```bash
# 查看 Ingress
kubectl get ingress -A
kubectl describe ingress <name>

# 查看 Ingress Controller 日志
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx --tail=100

# 查看 Ingress Controller 配置
kubectl exec -it -n ingress-nginx <controller-pod> -- cat /etc/nginx/nginx.conf | grep -A5 <host>
```

## 📌 NetworkPolicy

```bash
# 查看 NetworkPolicy
kubectl get networkpolicy -A
kubectl describe networkpolicy <name>

# 测试连通性
kubectl exec -it <pod-a> -- curl -m 5 <pod-b-ip>:<port>
kubectl exec -it <pod-a> -- nc -zv <pod-b-ip> <port>
```

## 📌 使用 netshoot 全面排查

```bash
# netshoot 是一个网络排查工具箱镜像
kubectl run netshoot --rm -it --image=nicolaka/netshoot -- /bin/bash

# 在 netshoot 中可使用的工具：
# curl, wget, ping, traceroute, mtr, nslookup, dig
# tcpdump, iperf3, netstat, ss, ip, nmap
# openssl, strace 等

# 常用操作示例
nslookup <svc-name>.<namespace>.svc.cluster.local
curl -v http://<svc-name>.<namespace>:<port>/health
traceroute <target-ip>
tcpdump -i eth0 -n port 80
```

## 📌 查看 Pod 网络配置

```bash
# Pod IP 地址
kubectl get pod <name> -o jsonpath='{.status.podIP}'

# Pod 所在节点
kubectl get pod <name> -o jsonpath='{.spec.nodeName}'

# Pod 的 DNS 配置
kubectl exec -it <pod-name> -- cat /etc/resolv.conf

# Pod 的网络命名空间（在节点上执行）
# 1. 找到容器 ID
kubectl get pod <name> -o jsonpath='{.status.containerStatuses[0].containerID}'
# 2. 在节点上查看
crictl inspect <container-id> | grep -i pid
nsenter -t <pid> -n ip addr
```
