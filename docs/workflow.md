# CI/CD 工作流说明

本文档详细说明了完整的 CI/CD 工作流程，帮助您理解每个步骤的作用和实现机制。

## 工作流概览

```mermaid
graph TB
    A[开发者修改代码] --> B[推送到 GitHub]
    B --> C{触发方式}
    
    C -->|手动| D[创建 PipelineRun]
    C -->|自动| E[Webhook 触发]
    
    D --> F[Tekton Pipeline 启动]
    E --> F
    
    F --> G[Task 1: 克隆代码]
    G --> H[Task 2: 构建镜像]
    H --> I[Task 3: 推送到 SWR]
    
    I --> J[构建完成]
    
    J --> K{是否更新配置}
    K -->|是| L[修改 Knative Service YAML]
    K -->|否| M[保持现有配置]
    
    L --> N[推送配置到 GitHub]
    M --> O[结束 CI 流程]
    
    N --> P[ArgoCD 检测变更]
    P --> Q[ArgoCD 同步]
    Q --> R[部署到 Knative]
    
    R --> S[Knative 创建 Revision]
    S --> T[应用运行]
    
    T --> U{有流量?}
    U -->|是| V[保持运行]
    U -->|否| W[缩容到零]
    
    V --> X[监控流量]
    X --> U
    
    W --> Y[等待新请求]
    Y --> Z[收到请求]
    Z --> AA[自动扩容]
    AA --> V
```

## 详细步骤说明

### 1. 代码开发和推送

#### 开发者操作

```powershell
# 修改代码
# 例如：编辑 main.go

# 提交更改
git add .
git commit -m "更新：添加新功能"

# 推送到 GitHub
git push origin main
```

**作用**：将最新代码保存到 GitHub 仓库，作为 CI/CD 的起点。

---

### 2. 触发 CI 流程

#### 方式一：手动触发（当前实现）

```powershell
# 创建 PipelineRun
.\kubectl.exe create -f tekton/pipelinerun.yaml

# 或者使用唯一名称避免冲突
$timestamp = Get-Date -Format "yyyyMMddHHmmss"
(Get-Content tekton/pipelinerun.yaml) -replace 'build-and-deploy-run-.*', "build-and-deploy-run-$timestamp" | .\kubectl.exe apply -f -
```

#### 方式二：自动触发（可选配置）

使用 Tekton Triggers 或 GitHub Webhooks 自动触发 Pipeline。

配置示例（可选实现）：

```yaml
# tekton/trigger.yaml（可选）
apiVersion: triggers.tekton.dev/v1beta1
kind: EventListener
metadata:
  name: github-listener
spec:
  serviceAccountName: tekton-build-sa
  triggers:
    - name: github-push
      bindings:
        - ref: github-push-binding
      template:
        ref: github-pipeline-template
```

---

### 3. Tekton Pipeline 执行

#### Task 1: 克隆代码

**任务定义**：`tekton/tasks.yaml` 中的 `git-clone`

**执行内容**：
1. 使用 GitHub SSH 密钥连接到仓库
2. 克隆指定分支的代码到工作空间
3. 验证代码完整性

**查看日志**：

```powershell
# 获取 PipelineRun 名称
$prName = (.\kubectl.exe get pipelinerun -o jsonpath='{.items[0].metadata.name}')

# 查看克隆任务日志
.\kubectl.exe logs -l tekton.dev/pipelineRun=$prName -l tekton.dev/pipelineTask=fetch-source
```

---

#### Task 2: 构建镜像

**任务定义**：`tekton/tasks.yaml` 中的 `build-and-push`

**执行内容**：
1. 使用 Kaniko 读取 Dockerfile
2. 构建多阶段镜像（构建阶段 + 运行阶段）
3. 优化镜像层缓存

**关键技术**：
- **Kaniko**：无需 Docker Daemon 的镜像构建工具
- **多阶段构建**：减小最终镜像大小
- **缓存**：加速后续构建

**查看日志**：

```powershell
# 查看构建任务日志
.\kubectl.exe logs -l tekton.dev/pipelineRun=$prName -l tekton.dev/pipelineTask=build-push-image
```

---

#### Task 3: 推送镜像

**任务定义**：集成在 `build-and-push` 任务中

**执行内容**：
1. 使用华为云 SWR 凭证进行认证
2. 推送镜像到指定仓库
3. 打标签（如 `latest`、版本号等）

**镜像完整路径**：
```
swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest
```

**验证推送**：

登录华为云控制台，查看 SWR 仓库中的镜像列表。

---

### 4. 更新部署配置（可选）

如果需要更新镜像标签或其他配置：

```powershell
# 编辑 Knative Service 配置
# 修改 knative/service.yaml 中的镜像标签

# 例如：将 :latest 改为 :v1.0.0
# image: swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:v1.0.0

# 提交并推送
git add knative/service.yaml
git commit -m "更新镜像版本到 v1.0.0"
git push origin main
```

---

### 5. ArgoCD 自动同步

#### ArgoCD 检测机制

ArgoCD 每 **3 分钟**轮询一次 Git 仓库（默认配置）。

**配置位置**：`argocd/application.yaml`

```yaml
syncPolicy:
  automated:
    prune: true       # 删除 Git 中不存在的资源
    selfHeal: true    # 自动修复配置漂移
```

#### 查看同步状态

```powershell
# 查看 Application 状态
.\kubectl.exe get application hello-world-app -n argocd

# 查看详细同步信息
.\kubectl.exe describe application hello-world-app -n argocd

# 手动触发同步（如果不想等待）
.\kubectl.exe patch application hello-world-app -n argocd \
  --type merge \
  --patch '{"operation":{"initiatedBy":{"username":"admin"},"sync":{}}}'
```

#### ArgoCD UI 查看

```powershell
# 端口转发
.\kubectl.exe port-forward svc/argocd-server -n argocd 8080:443

# 访问 https://localhost:8080
# 查看应用状态、同步历史、资源树等
```

---

### 6. Knative 部署

#### Knative Revision 创建

每次更新 Knative Service 配置，Knative 都会创建一个新的 **Revision**（版本）。

```powershell
# 查看所有 Revisions
.\kubectl.exe get revisions

# 查看 Revision 详情
.\kubectl.exe describe revision <revision-name>
```

#### 流量分配

默认情况下，所有流量都会路由到最新的 Revision：

```yaml
# 100% 流量到最新版本
spec:
  traffic:
  - latestRevision: true
    percent: 100
```

**高级用法：蓝绿部署**

```yaml
# 50% 流量到新版本，50% 到旧版本
spec:
  traffic:
  - revisionName: hello-world-00001
    percent: 50
  - revisionName: hello-world-00002
    percent: 50
```

---

### 7. 自动扩缩容

#### Knative 扩缩容机制

**触发条件**：

| 场景 | 动作 | 时间 |
|------|------|------|
| 无流量 | 缩容到 0 | 30 秒后 |
| 收到请求（从 0 扩容） | 启动 Pod | 冷启动（~3-10 秒） |
| 并发超过阈值 | 增加 Pod | 立即 |
| 并发低于阈值 | 减少 Pod | 60 秒后 |

**配置参数**（在 `knative/service.yaml` 中）：

```yaml
annotations:
  autoscaling.knative.dev/minScale: "0"    # 最小 0 个 Pod
  autoscaling.knative.dev/maxScale: "10"   # 最大 10 个 Pod
  autoscaling.knative.dev/target: "100"    # 每个 Pod 100 并发
```

#### 观察扩缩容

```powershell
# 实时查看 Pod 数量
.\kubectl.exe get pods -l serving.knative.dev/service=hello-world -w

# 查看自动扩缩容日志
.\kubectl.exe logs -n knative-serving -l app=autoscaler
```

#### 压力测试

使用工具如 `hey` 或 `ab` 测试自动扩缩容：

```powershell
# 安装 hey（Go 工具）
go install github.com/rakyll/hey@latest

# 获取 Service URL
$url = (.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}')

# 发送 1000 个请求，50 个并发
hey -n 1000 -c 50 $url

# 观察 Pod 自动扩容
.\kubectl.exe get pods -l serving.knative.dev/service=hello-world -w
```

---

### 8. 访问应用

#### 获取 Service URL

```powershell
# 获取 Knative Service URL
.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}'

# 输出示例：
# http://hello-world.default.knative.com
```

#### 本地访问（如果没有外部 DNS）

```powershell
# 方式一：使用 curl 指定 Host
$serviceUrl = (.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}')
$ingressIp = (.\kubectl.exe get svc -n knative-serving kourier -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

curl -H "Host: hello-world.default.knative.com" http://$ingressIp

# 方式二：端口转发
.\kubectl.exe port-forward -n knative-serving svc/kourier 8080:80

# 然后访问：http://localhost:8080
# 发送请求时添加 Host 头：
curl -H "Host: hello-world.default.knative.com" http://localhost:8080
```

---

## 完整流程示例

### 场景：更新应用并发布新版本

```powershell
# 1. 修改代码
# 编辑 main.go，添加新功能

# 2. 本地测试（可选）
go run main.go
# 访问 http://localhost:8080

# 3. 提交代码
git add main.go
git commit -m "feat: 添加新功能"
git push origin main

# 4. 触发构建
$timestamp = Get-Date -Format "yyyyMMddHHmmss"
(Get-Content tekton/pipelinerun.yaml) -replace 'build-and-deploy-run-.*', "build-and-deploy-run-$timestamp" | .\kubectl.exe apply -f -

# 5. 监控构建进度
$prName = (.\kubectl.exe get pipelinerun --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1].metadata.name}')
.\kubectl.exe logs -f -l tekton.dev/pipelineRun=$prName

# 6. 等待构建完成
.\kubectl.exe wait --for=condition=Succeeded pipelinerun/$prName --timeout=600s

# 7. 更新 Knative Service 配置（如果需要更改镜像标签）
# 编辑 knative/service.yaml
git add knative/service.yaml
git commit -m "chore: 更新镜像到新版本"
git push origin main

# 8. 等待 ArgoCD 自动同步（3 分钟内）
# 或手动触发同步
.\kubectl.exe -n argocd patch app hello-world-app --type json -p='[{"op": "replace", "path": "/operation", "value": {"sync": {}}}]'

# 9. 验证部署
.\kubectl.exe get ksvc hello-world
.\kubectl.exe get revisions

# 10. 测试新版本
$url = (.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}')
curl $url
```

---

## 工作流优化建议

### 1. 使用镜像标签版本化

```yaml
# 不推荐：始终使用 latest
image: swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest

# 推荐：使用语义化版本或 Git SHA
image: swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:v1.2.3
# 或
image: swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:abc1234
```

### 2. 配置 Tekton Webhook

自动化触发构建，无需手动创建 PipelineRun。

### 3. 实现灰度发布

```yaml
# knative/service.yaml 流量分配
spec:
  traffic:
  - revisionName: hello-world-00001  # 旧版本
    percent: 90
  - revisionName: hello-world-00002  # 新版本
    percent: 10
```

### 4. 添加测试 Task

在 Pipeline 中添加单元测试、集成测试等 Task。

### 5. 监控和告警

集成 Prometheus + Grafana 监控 Knative 和 Tekton。

---

## 下一步

- **故障排查**：参考 [troubleshooting.md](troubleshooting.md)
- **高级配置**：参考官方文档
- **生产环境**：配置 HTTPS、自定义域名、监控等

---

**工作流的核心价值**：自动化、可重复、可追溯！ 🚀
