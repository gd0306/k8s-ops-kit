# kubectl 基础命令速查

> 日常使用频率最高的命令，按场景分类整理。

## 📌 集群信息

```bash
# 查看集群信息
kubectl cluster-info

# 查看所有节点
kubectl get nodes -o wide

# 查看 API 版本
kubectl api-versions

# 查看 API 资源类型
kubectl api-resources

# 查看当前上下文
kubectl config current-context

# 切换上下文
kubectl config use-context <context-name>

# 列出所有上下文
kubectl config get-contexts
```

## 📌 命名空间

```bash
# 查看所有命名空间
kubectl get namespaces

# 创建命名空间
kubectl create namespace <name>

# 设置默认命名空间
kubectl config set-context --current --namespace=<name>

# 查看所有命名空间下的资源
kubectl get pods --all-namespaces   # 或 -A
```

## 📌 Pod 操作

```bash
# 查看 Pod 列表
kubectl get pods
kubectl get pods -o wide                    # 显示更多信息（节点、IP 等）
kubectl get pods -w                         # 实时监听变化
kubectl get pods --sort-by='.status.phase'  # 按状态排序

# 查看 Pod 详情
kubectl describe pod <pod-name>

# 查看 Pod 日志
kubectl logs <pod-name>
kubectl logs <pod-name> -c <container>   # 多容器 Pod 指定容器
kubectl logs <pod-name> --previous       # 查看上一个容器的日志（崩溃排查）
kubectl logs <pod-name> -f               # 实时追踪日志
kubectl logs <pod-name> --tail=100       # 最近 100 行
kubectl logs <pod-name> --since=1h       # 最近 1 小时

# 进入 Pod 容器
kubectl exec -it <pod-name> -- /bin/bash
kubectl exec -it <pod-name> -c <container> -- /bin/sh

# 端口转发
kubectl port-forward pod/<pod-name> 8080:80

# 删除 Pod
kubectl delete pod <pod-name>
kubectl delete pod <pod-name> --grace-period=0 --force  # 强制删除
```

## 📌 Deployment 操作

```bash
# 查看 Deployment
kubectl get deployments
kubectl describe deployment <name>

# 创建 Deployment
kubectl create deployment <name> --image=<image> --replicas=3

# 更新镜像
kubectl set image deployment/<name> <container>=<new-image>

# 扩缩容
kubectl scale deployment <name> --replicas=5

# 自动扩缩容
kubectl autoscale deployment <name> --min=2 --max=10 --cpu-percent=80

# 回滚
kubectl rollout undo deployment/<name>
kubectl rollout undo deployment/<name> --to-revision=2

# 查看发布状态
kubectl rollout status deployment/<name>
kubectl rollout history deployment/<name>

# 暂停/恢复发布
kubectl rollout pause deployment/<name>
kubectl rollout resume deployment/<name>

# 重启（滚动重启所有 Pod）
kubectl rollout restart deployment/<name>
```

## 📌 Service 操作

```bash
# 查看 Service
kubectl get services   # 或 svc
kubectl describe svc <name>

# 创建 Service（暴露 Deployment）
kubectl expose deployment <name> --port=80 --target-port=8080 --type=ClusterIP
kubectl expose deployment <name> --port=80 --type=NodePort
kubectl expose deployment <name> --port=80 --type=LoadBalancer

# 查看 Endpoints
kubectl get endpoints <service-name>
```

## 📌 ConfigMap & Secret

```bash
# 创建 ConfigMap
kubectl create configmap <name> --from-literal=key=value
kubectl create configmap <name> --from-file=config.properties

# 创建 Secret
kubectl create secret generic <name> --from-literal=password=123456
kubectl create secret docker-registry <name> \
  --docker-server=<server> \
  --docker-username=<user> \
  --docker-password=<pass>

# 查看 Secret（base64 解码）
kubectl get secret <name> -o jsonpath='{.data.password}' | base64 -d
```

## 📌 资源管理通用操作

```bash
# 应用 YAML
kubectl apply -f <file.yaml>
kubectl apply -f <directory>/
kubectl apply -f https://url/to/manifest.yaml

# 删除资源
kubectl delete -f <file.yaml>
kubectl delete <resource-type> <name>

# Dry run（预览不执行）
kubectl apply -f <file.yaml> --dry-run=client
kubectl apply -f <file.yaml> --dry-run=server

# 导出当前资源为 YAML
kubectl get <resource> <name> -o yaml > export.yaml

# 编辑资源
kubectl edit <resource> <name>

# 打标签
kubectl label <resource> <name> env=prod
kubectl label <resource> <name> env-          # 删除标签

# 按标签筛选
kubectl get pods -l app=nginx
kubectl get pods -l 'env in (prod,staging)'

# 打注解
kubectl annotate <resource> <name> description="my app"
```

## 📌 常用缩写

| 全称 | 缩写 |
|------|------|
| namespaces | ns |
| pods | po |
| services | svc |
| deployments | deploy |
| replicasets | rs |
| statefulsets | sts |
| daemonsets | ds |
| configmaps | cm |
| persistentvolumeclaims | pvc |
| persistentvolumes | pv |
| ingresses | ing |
| nodes | no |
| serviceaccounts | sa |

## 💡 实用技巧

```bash
# 设置别名（加到 ~/.zshrc 或 ~/.bashrc）
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgs='kubectl get svc'
alias kgd='kubectl get deployments'
alias kga='kubectl get all'
alias kdp='kubectl describe pod'
alias kl='kubectl logs'
alias kaf='kubectl apply -f'

# 开启 kubectl 自动补全
# Bash
source <(kubectl completion bash)
# Zsh
source <(kubectl completion zsh)
```
