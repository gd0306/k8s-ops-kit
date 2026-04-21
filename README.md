# 🚀 K8s Ops Kit

> 一份系统化的 Kubernetes 运维知识体系，涵盖命令速查、模板参考、排障指南和最佳实践。

这是一个 **Skill 类型** 的项目——不是一个需要安装运行的应用，而是一套可直接查阅、复制使用的 K8s 运维知识库。适合收藏为日常运维参考手册。

## 🎯 这个 Skill 能帮你什么

- ✅ 快速查找常用 kubectl 命令，不用反复搜索
- ✅ 直接复制生产可用的 YAML 模板，避免从零编写
- ✅ 按场景排查问题（Pod / 网络 / 存储 / 节点）
- ✅ 参考实用脚本片段，提升运维效率
- ✅ 了解进阶主题：Helm、监控、CI/CD、安全

## 📖 知识目录

### 📋 命令速查 (Cheat Sheet)
| 主题 | 说明 |
|------|------|
| [kubectl 基础命令](cheatsheet/kubectl-basics.md) | 日常操作必备命令 |
| [调试与排查命令](cheatsheet/debugging.md) | 问题定位利器 |
| [网络相关命令](cheatsheet/networking.md) | 网络排查专用 |

### 📝 YAML 模板参考 (Templates)
| 模板 | 说明 |
|------|------|
| [Deployment](templates/deployment/) | 部署模板（基础版 / 生产级） |
| [Service](templates/service/) | 服务暴露模板 |
| [Ingress](templates/ingress/) | 入口流量管理 |
| [CronJob](templates/cronjob/) | 定时任务模板 |
| [RBAC](templates/rbac/) | 权限控制模板 |
| [ConfigMap & Secret](templates/config/) | 配置管理模板 |

### 🔧 实用脚本片段 (Scripts)
| 脚本 | 说明 |
|------|------|
| [Pod 异常排查](scripts/troubleshoot-pod.sh) | Pod 问题诊断流程 |
| [资源清理](scripts/cleanup.sh) | 清理失效资源 |
| [资源使用率检查](scripts/resource-check.sh) | 集群资源概览 |
| [日志收集](scripts/collect-logs.sh) | 批量收集日志 |
| [健康检查](scripts/health-check.sh) | 集群健康状态检查 |

### 🔍 排障指南 (Troubleshooting)
| 场景 | 说明 |
|------|------|
| [Pod 常见问题](troubleshooting/pod-issues.md) | CrashLoopBackOff、ImagePullBackOff 等 |
| [网络问题排查](troubleshooting/network-issues.md) | DNS、Service、连通性问题 |
| [存储问题排查](troubleshooting/storage-issues.md) | PV/PVC 绑定、挂载失败等 |
| [节点问题排查](troubleshooting/node-issues.md) | NotReady、资源不足等 |

### 📚 进阶指南 (Guides)
| 主题 | 说明 |
|------|------|
| [Helm 使用指南](guides/helm.md) | 包管理与部署 |
| [监控体系搭建](guides/monitoring.md) | Prometheus + Grafana |
| [CI/CD 与 K8s](guides/cicd.md) | 持续交付集成 |
| [K8s 安全最佳实践](guides/security.md) | 安全加固 |

## 🗺️ 学习路径推荐

```
🟢 入门：kubectl 基础命令 → YAML 模板（基础版） → Pod 常见问题
        ↓
🟡 进阶：调试命令 → 脚本片段 → 网络/存储排障 → Helm 指南
        ↓
🔴 高级：生产级模板 → 安全最佳实践 → 监控体系 → CI/CD 集成
```

## 📂 如何使用

### 方式一：作为 Skill 添加到 AI Agent

这是本项目的推荐用法——将它作为知识技能挂载到你的 AI 智能体中：

**GitHub Copilot（VS Code）：**
1. 打开 VS Code 设置，搜索 `github.copilot.chat.codeGeneration.instructions`
2. 添加本项目路径作为指令来源：
   ```json
   {
     "github.copilot.chat.codeGeneration.instructions": [
       { "file": "/path/to/k8s-ops-kit/.github/copilot-instructions.md" }
     ]
   }
   ```
3. 或者直接将 `k8s-ops-kit` 文件夹添加到你的 VS Code 工作区中，Copilot 会自动读取 `.github/copilot-instructions.md`

**Claude Code（Terminal）：**
1. 在项目根目录创建或编辑 `.claude/settings.json`，将本知识库路径添加为 skill：
   ```json
   {
     "skills": [
       "/path/to/k8s-ops-kit"
     ]
   }
   ```
2. 或者在对话中使用 `/add-skill` 命令直接添加：
   ```
   /add-skill /path/to/k8s-ops-kit
   ```
3. Claude Code 会自动读取项目中的 `.github/copilot-instructions.md` 作为指令，并索引整个知识库内容

**其他 Agent / GPTs：**
1. 将 `cheatsheet/`、`templates/`、`troubleshooting/` 等目录下的文件作为知识库上传
2. 将 `.github/copilot-instructions.md` 中的内容作为 System Prompt 使用

**添加后的使用示例：**
```
👤 "帮我写一个生产级的 Deployment YAML"
🤖 → 从 templates/deployment/production.yaml 中获取模板并定制

👤 "Pod 一直 CrashLoopBackOff 怎么排查"
🤖 → 从 troubleshooting/pod-issues.md 给出排查步骤

👤 "怎么查看哪些 Pod 不是 Running 状态"
🤖 → 从 cheatsheet/debugging.md 给出命令
```

### 方式二：直接查阅

无需安装任何依赖：
1. **在线浏览** — 直接在 GitHub 上阅读各文档
2. **复制使用** — 将命令、YAML 模板或脚本片段复制到你的环境中
3. **本地克隆** — `git clone` 后作为离线参考手册

## 🤝 贡献

欢迎提交 Issue 和 PR！如果你有好用的命令、模板或排障经验，欢迎分享。

## 📄 License

MIT License
