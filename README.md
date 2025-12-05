# Knative + Tekton + ArgoCD CI/CD 实践案例

![Knative](https://img.shields.io/badge/Knative-Serverless-blue)
![Tekton](https://img.shields.io/badge/Tekton-CI/CD-green)
![ArgoCD](https://img.shields.io/badge/ArgoCD-GitOps-orange)
![Go](https://img.shields.io/badge/Go-1.21-00ADD8)

一个完整的云原生 CI/CD 示例项目，展示如何使用 Knative、Tekton 和 ArgoCD 构建现代化的应用交付流程。

## 📋 项目概述

本项目是一个简单但完备的 CI/CD 实践案例，包含：

- **Go Hello World 应用**：一个简单的 HTTP 服务器
- **Tekton Pipeline**：自动化构建和推送 Docker 镜像到华为云 SWR
- **Knative Service**：Serverless 部署，支持自动扩缩容（包括缩容到零）
- **ArgoCD**：GitOps 自动部署和配置管理

## 🏗️ 技术栈

- **应用框架**：Go 1.21（标准库，无外部依赖）
- **容器化**：Docker 多阶段构建
- **CI/CD**：Tekton Pipelines
- **部署平台**：Knative Serving
- **GitOps**：ArgoCD
- **镜像仓库**：华为云 SWR
- **代码仓库**：GitHub
- **Kubernetes**：CCE 1.33

## 📁 项目结构

```
knative-test/
├── main.go                    # Go 应用主文件
├── go.mod                     # Go 模块定义
├── Dockerfile                 # Docker 镜像构建文件
├── .gitignore                 # Git 忽略文件
├── README.md                  # 项目说明文档（本文件）
├── k8s/                       # Kubernetes 配置目录
│   ├── secret-swr.yaml        # 华为云 SWR 镜像仓库凭证
│   └── secret-github.yaml     # GitHub SSH 密钥配置
├── tekton/                    # Tekton Pipeline 配置
│   ├── tasks.yaml             # Tekton Tasks 定义
│   ├── pipeline.yaml          # Pipeline 定义
│   └── pipelinerun.yaml       # PipelineRun 示例
├── knative/                   # Knative 配置目录
│   └── service.yaml           # Knative Service 定义
├── argocd/                    # ArgoCD 配置目录
│   └── application.yaml       # ArgoCD Application 定义
└── docs/                      # 文档目录
    ├── setup-guide.md         # 环境配置指南
    ├── workflow.md            # CI/CD 工作流说明
    └── troubleshooting.md     # 故障排查指南
```

## 🚀 快速开始

### 前置要求

- Kubernetes 1.33+ 集群（已配置 kubeconfig）
- kubectl 命令行工具
- 已安装以下组件：
  - Knative Serving
  - Tekton Pipelines
  - ArgoCD
- 华为云 SWR 镜像仓库账号
- GitHub 账号和仓库访问权限

### 立即开始

**完整的手动操作指南请查看：[MANUAL_GUIDE.md](MANUAL_GUIDE.md)**

该指南包含：
- ✅ 详细的步骤说明
- ✅ 命令示例
- ✅ 验证方法
- ✅ 故障排查建议

### 快速概览

1. **部署 Tekton Resources**
   ```bash
   .\kubectl.exe apply -f tekton/tasks.yaml
   .\kubectl.exe apply -f tekton/pipeline.yaml
   ```

2. **部署 Knative Service**
   ```bash
   .\kubectl.exe apply -f knative/service.yaml
   ```

3. **推送代码到 GitHub**
   ```bash
   git init
   git add .
   git commit -m "Initial commit"
   git remote add origin git@github.com:xiejiajia01/knative-test.git
   git branch -M main
   git push -u origin main
   ```

4. **触发构建**（详见 MANUAL_GUIDE.md）

5. **验证部署**
   ```bash
   .\kubectl.exe get ksvc hello-world
   curl $(.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}')
   ```

## 🔄 CI/CD 工作流

详细的工作流说明请参考 [docs/workflow.md](docs/workflow.md)

```mermaid
graph LR
    A[开发者推送代码] --> B[GitHub 仓库]
    B --> C[手动触发 Tekton Pipeline]
    C --> D[克隆代码]
    D --> E[构建 Docker 镜像]
    E --> F[推送到华为云 SWR]
    F --> G[更新 Knative Service 配置]
    G --> H[推送配置到 GitHub]
    H --> I[ArgoCD 检测变更]
    I --> J[自动同步部署]
    J --> K[Knative 运行应用]
```

## 📊 Knative 自动扩缩容

Knative Service 配置了以下自动扩缩容参数：

- **最小副本数**：0（可以缩容到零，节省资源）
- **最大副本数**：10
- **并发目标**：每个 Pod 100 个并发请求

当没有流量时，Knative 会自动将应用缩容到零。当有新请求时，会自动扩容（冷启动）。

## 🛠️ 常用命令

### 查看资源状态

```powershell
# 查看 Knative Service
.\kubectl.exe get ksvc

# 查看 Tekton PipelineRun
.\kubectl.exe get pipelinerun

# 查看 ArgoCD Application
.\kubectl.exe get application -n argocd

# 查看 Pods
.\kubectl.exe get pods
```

### 查看日志

```powershell
# 查看应用日志
.\kubectl.exe logs -l serving.knative.dev/service=hello-world -c user-container

# 查看 Tekton Pipeline 日志
.\kubectl.exe logs -l tekton.dev/pipelineRun=<pipelinerun-name>

# 查看 ArgoCD 同步日志
.\kubectl.exe logs -n argocd -l app.kubernetes.io/name=argocd-application-controller
```

### 更新配置

```powershell
# 修改 Knative Service 配置
# 编辑 knative/service.yaml，然后：
git add knative/service.yaml
git commit -m "更新 Knative Service 配置"
git push

# ArgoCD 会自动检测变更并部署
```

## 🔧 故障排查

常见问题和解决方案请参考 [docs/troubleshooting.md](docs/troubleshooting.md)

## 📚 延伸阅读

- [Knative 官方文档](https://knative.dev/docs/)
- [Tekton 官方文档](https://tekton.dev/docs/)
- [ArgoCD 官方文档](https://argo-cd.readthedocs.io/)
- [华为云 SWR 文档](https://support.huaweicloud.com/swr/index.html)

## 📝 许可证

MIT License

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 👤 作者

谢佳佳 (xiejiajia01)

---

**祝您使用愉快！** 🎉
