# START_HERE.md

# 🚀 开始使用 Knative CI/CD 项目

欢迎！这是一个完整的 Knative + Tekton + ArgoCD CI/CD 实践案例。

---

## 📖 阅读顺序

### 1. 首先阅读：项目概述
👉 **[README.md](README.md)**
- 了解项目的技术栈
- 查看项目结构
- 理解 CI/CD 工作流

### 2. 然后操作：手动部署指南
👉 **[MANUAL_GUIDE.md](MANUAL_GUIDE.md)** ⭐️ **主要操作文档**
- 详细的手动操作步骤（第一步到第八步）
- 每步包含命令示例和验证方法
- 包含故障排查建议

### 3. 需要时参考

#### 详细配置说明
👉 **[docs/setup-guide.md](docs/setup-guide.md)**
- Kubectl 安装
- 集群和组件验证
- SSH 密钥配置详解
- ArgoCD 配置

#### CI/CD 工作流详解
👉 **[docs/workflow.md](docs/workflow.md)**
- 完整流程图
- 每个步骤的技术细节
- Knative 自动扩缩容机制
- 工作流优化建议

#### 故障排查
👉 **[docs/troubleshooting.md](docs/troubleshooting.md)**
- 14 个常见问题及解决方案
- 调试命令
- 诊断步骤

---

## 🗂️ 项目文件结构

```
knative-test/
├── START_HERE.md              ← 你在这里
├── MANUAL_GUIDE.md            ← ⭐️ 主要操作指南
├── README.md                  ← 项目概述
├── main.go                    ← Go 应用代码
├── go.mod                     ← Go 模块定义
├── Dockerfile                 ← Docker 镜像构建文件
├── kubectl.exe                ← Kubectl 工具
│
├── k8s/                       ← Kubernetes 配置
│   ├── secret-swr.yaml        ← 华为云 SWR 凭证（已应用✓）
│   └── secret-github.yaml     ← GitHub SSH 密钥说明
│
├── tekton/                    ← Tekton Pipeline 配置
│   ├── tasks.yaml             ← Git 克隆 + Docker 构建任务
│   ├── pipeline.yaml          ← CI Pipeline
│   └── pipelinerun.yaml       ← 触发构建模板
│
├── knative/                   ← Knative 配置
│   └── service.yaml           ← Knative Service 定义
│
├── argocd/                    ← ArgoCD 配置
│   └── application.yaml       ← GitOps 应用定义
│
└── docs/                      ← 详细文档
    ├── setup-guide.md         ← 环境配置详解
    ├── workflow.md            ← CI/CD 工作流说明
    └── troubleshooting.md     ← 故障排查指南
```

---

## ✅ 当前状态

- ✅ SSH 密钥已生成并配置（Secret: `github-ssh-secret`）
- ✅ 华为云 SWR 凭证已配置（Secret: `swr-secret`）
- ⏸️ 代码需要推送到 GitHub（第一步）
- ⏸️ Tekton Tasks 和 Pipeline 需要部署
- ⏸️ 触发构建生成镜像
- ⏸️ Knative Service 需要部署（使用构建好的镜像）

---

## 🎯 下一步操作

### 立即开始部署

打开 **[MANUAL_GUIDE.md](MANUAL_GUIDE.md)** 并从第一步开始：

```bash
# 第一步：部署 Tekton Tasks
.\kubectl.exe apply -f tekton/tasks.yaml
```

---

## 💡 快速提示

### 查看资源状态
```bash
# 查看所有 Knative Services
.\kubectl.exe get ksvc

# 查看所有 Tekton PipelineRuns
.\kubectl.exe get pipelinerun

# 查看所有 Pods
.\kubectl.exe get pods
```

### 查看日志
```bash
# Knative 应用日志
.\kubectl.exe logs -l serving.knative.dev/service=hello-world -c user-container

# Tekton Pipeline 日志
.\kubectl.exe logs -l tekton.dev/pipelineRun=<pipelinerun-name>
```

---

## 🆘 需要帮助？

1. **遇到错误？** → 查看 [docs/troubleshooting.md](docs/troubleshooting.md)
2. **不理解某个步骤？** → 查看 [docs/setup-guide.md](docs/setup-guide.md)
3. **想了解原理？** → 查看 [docs/workflow.md](docs/workflow.md)

---

**准备好了吗？打开 [MANUAL_GUIDE.md](MANUAL_GUIDE.md) 开始吧！** 🚀
