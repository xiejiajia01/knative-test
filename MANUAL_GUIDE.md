# Knative CI/CD 手动操作指南

完整的手动操作步骤，从部署到验证。

---

## 📋 前提条件检查

✅ Kubernetes 集群已连接（kubectl 可用）  
✅ Knative Serving 已安装  
✅ Tekton Pipelines 已安装  
✅ ArgoCD 已安装  
✅ GitHub SSH 密钥已配置（Secret: `github-ssh-secret`）  
✅ 华为云 SWR 凭证已创建（Secret: `swr-secret`）

---

## 第一步：推送代码到 GitHub

> **为什么先推送代码？**  
> Tekton Pipeline 需要从 GitHub 克隆代码才能构建镜像，所以必须先让代码在 GitHub 上可用。

```bash
# 初始化 Git 仓库
git init

# 添加所有文件
git add .

# 提交
git commit -m "Initial commit: Knative CI/CD project"

# 设置主分支
git branch -M main

# 添加远程仓库
git remote add origin git@github.com:xiejiajia01/knative-test.git

# 推送代码
git push -u origin main
```

**验证：**
访问 https://github.com/xiejiajia01/knative-test，确认代码已上传。

---

## 第二步：部署 Tekton Tasks

```bash
.\kubectl.exe apply -f tekton/tasks.yaml
```

**验证：**
```bash
.\kubectl.exe get tasks -n default
```

应该看到：
- `git-clone`
- `build-and-push`

---

## 第三步：部署 Tekton Pipeline

```bash
.\kubectl.exe apply -f tekton/pipeline.yaml
```

**验证：**
```bash
.\kubectl.exe get pipelines -n default
```

应该看到：
- `build-and-deploy`

---

## 第四步：触发 Tekton Pipeline 构建镜像

> **为什么先构建镜像？**  
> Knative Service 配置中引用了镜像 `swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest`。  
> 如果镜像不存在，Knative Service 会因为 ImagePullBackOff 而失败。

**创建 PipelineRun：**

方式一：直接应用（会失败因为名称冲突，需要手动编辑）
```bash
# 先查看文件
cat tekton/pipelinerun.yaml

# 手动编辑 metadata.name，将 $(date +%s) 替换为时间戳
# 例如：build-and-deploy-run-20231204001
```

方式二：使用临时文件（推荐）
```bash
# Windows PowerShell
$timestamp = Get-Date -Format "yyyyMMddHHmmss"
$content = Get-Content "tekton/pipelinerun.yaml" -Raw
$content = $content -replace 'build-and-deploy-run-\$\(date \+%s\)', "build-and-deploy-run-$timestamp"
$content | .\kubectl.exe apply -f -
```

**监控构建进度：**
```bash
# 查看所有 PipelineRuns
.\kubectl.exe get pipelinerun

# 查看最新的 PipelineRun 详情
.\kubectl.exe describe pipelinerun <pipelinerun-name>

# 实时查看日志（替换 <pipelinerun-name>）
.\kubectl.exe logs -f -l tekton.dev/pipelineRun=<pipelinerun-name>
```

**等待构建完成**（约 3-5 分钟）

**验证镜像已推送：**
- 登录华为云控制台
- 访问 SWR（容器镜像服务）
- 检查命名空间 `knative-xie` 中是否有 `hello-world` 镜像

---

## 第五步：部署 Knative Service

> **现在可以部署了！**  
> 镜像已经构建并推送到华为云 SWR，Knative Service 可以成功拉取镜像。

```bash
.\kubectl.exe apply -f knative/service.yaml
```

**验证：**
```bash
.\kubectl.exe get ksvc hello-world -n default
```

**等待 Service Ready**（可能需要 1-2 分钟）：
```bash
.\kubectl.exe get ksvc hello-world -n default -w
```

当 `READY` 列显示 `True` 时，按 `Ctrl+C` 退出。

**获取 Service URL：**
```bash
.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}'
```

---

## 第六步：验证应用运行

**检查 Revision：**
```bash
.\kubectl.exe get revisions
```

**查看 Pod：**
```bash
.\kubectl.exe get pods -l serving.knative.dev/service=hello-world
```

> 注意：如果没有流量，Pod 可能不存在（已缩容到零），这是正常的。

**访问应用：**
```bash
# 获取 URL
$url = (.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}')
Write-Host "Service URL: $url"

# 访问（会触发自动扩容）
curl $url
```

**预期输出：**
```
🎉 Hello World from Knative!

主机名: hello-world-00001-deployment-xxxxx
请求路径: /
请求方法: GET
```

---

## 第七步：部署 ArgoCD Application（可选）

```bash
.\kubectl.exe apply -f argocd/application.yaml
```

**验证：**
```bash
.\kubectl.exe get application hello-world-app -n argocd
```

**访问 ArgoCD UI：**
```bash
# 端口转发
.\kubectl.exe port-forward svc/argocd-server -n argocd 8080:443

# 获取管理员密码
.\kubectl.exe get secret argocd-initial-admin-secret -n argocd -o jsonpath="{.data.password}" | ForEach-Object { [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($_)) }

# 浏览器访问：https://localhost:8080
# 用户名：admin
# 密码：上面获取的密码
```

---

## 第八步：测试完整 CI/CD 流程

> **重要说明：** 当前配置下，代码推送**不会自动触发**镜像构建。需要手动触发 Tekton Pipeline。

### 完整流程

1. **修改代码**：
   ```bash
   # 编辑 main.go，例如修改欢迎消息
   # 例如：将 "Hello World" 改为 "Hello Knative v2"
   ```

2. **提交并推送到 GitHub**：
   ```bash
   git add main.go
   git commit -m "Update: Change welcome message to v2"
   git push origin main
   ```

3. **手动触发 Tekton Pipeline 构建新镜像**：
   
   > ⚠️ **关键步骤**：推送代码后，必须手动触发 Pipeline 才能构建新镜像！
   
   ```powershell
   # 使用新的 PipelineRun 名称（避免冲突）
   $timestamp = Get-Date -Format "yyyyMMddHHmmss"
   $content = Get-Content "tekton/pipelinerun.yaml" -Raw
   $content = $content -replace 'name: build-and-deploy-run$', "name: build-and-deploy-run-$timestamp"
   $content | .\kubectl.exe apply -f -
   
   # 监控构建进度
   .\kubectl.exe get pipelinerun -w
   ```

4. **等待镜像构建完成**（约 3-5 分钟）：
   ```bash
   # 查看构建状态
   .\kubectl.exe get pipelinerun
   
   # 查看详细日志
   .\kubectl.exe logs -l tekton.dev/pipelineRun=build-and-deploy-run-$timestamp
   ```

5. **Knative 自动部署新镜像**：
   
   如果使用 `latest` 标签，Knative 需要手动触发更新：
   ```bash
   # 方式1：重启 Knative Service
   .\kubectl.exe rollout restart ksvc hello-world
   
   # 方式2：添加注解触发更新
   .\kubectl.exe annotate ksvc hello-world update="$(Get-Date -Format 'yyyyMMddHHmmss')" --overwrite
   ```
   
   或者使用带版本号的镜像标签（推荐）：
   ```bash
   # 修改 knative/service.yaml，使用新标签
   # image: swr.../hello-world:v2
   
   git add knative/service.yaml
   git commit -m "Update image tag to v2"
   git push origin main
   ```

6. **ArgoCD 自动同步**（如果已配置）：
   - ArgoCD 检测到 `knative/service.yaml` 变化
   - 自动应用到集群（约 3 分钟内）
   - 或手动同步：在 ArgoCD UI 点击 "Sync"

### 自动化改进建议

**当前限制：** 需要手动触发 Pipeline

**改进方案：**
1. **配置 GitHub Webhook + Tekton Triggers**
   - 代码推送自动触发构建
   - 需要额外配置 EventListener 和 TriggerBinding

2. **使用 ArgoCD Image Updater**
   - 自动检测新镜像
   - 自动更新 Knative Service

3. **使用语义化版本标签**
   - 避免 `latest` 标签的缓存问题
   - 例如：`v1.0.0`, `v1.0.1`

---

## 常用命令

### 查看资源状态
```bash
# 所有 Knative Services
.\kubectl.exe get ksvc

# 所有 Tekton PipelineRuns
.\kubectl.exe get pipelinerun

# 所有 Pods
.\kubectl.exe get pods

# 所有 Secrets
.\kubectl.exe get secrets
```

### 查看日志
```bash
# Knative 应用日志
.\kubectl.exe logs -l serving.knative.dev/service=hello-world -c user-container

# 特定 Pod 日志
.\kubectl.exe logs <pod-name>

# Tekton Pipeline 日志
.\kubectl.exe logs -l tekton.dev/pipelineRun=<pipelinerun-name>
```

### 删除资源
```bash
# 删除 Knative Service
.\kubectl.exe delete ksvc hello-world

# 删除 PipelineRun
.\kubectl.exe delete pipelinerun <pipelinerun-name>

# 删除所有 PipelineRuns
.\kubectl.exe delete pipelinerun --all
```

---

## 故障排查

### 问题：Knative Service 未 Ready

**检查 Pod 状态：**
```bash
.\kubectl.exe get pods
.\kubectl.exe describe pod <pod-name>
```

**检查事件：**
```bash
.\kubectl.exe get events --sort-by=.metadata.creationTimestamp
```

**常见原因：**
- 镜像拉取失败（检查 Secret）
- 应用启动失败（检查日志）
- 健康检查失败

### 问题：Pipeline 构建失败

**查看详细日志：**
```bash
.\kubectl.exe describe pipelinerun <pipelinerun-name>
.\kubectl.exe logs -l tekton.dev/pipelineRun=<pipelinerun-name>
```

**常见原因：**
- Git 克隆失败（检查 SSH Secret）
- Docker 构建失败（检查 Dockerfile）
- 镜像推送失败（检查 SWR 凭证）

### 问题：无法访问 Knative Service

**使用端口转发：**
```bash
.\kubectl.exe port-forward -n knative-serving svc/kourier 8081:80

# 在另一个终端
$host = (.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}' | ForEach-Object { ([System.Uri]$_).Host })
curl -H "Host: $host" http://localhost:8081
```

---

## 更多帮助

- **详细配置说明**：查看 `docs/setup-guide.md`
- **CI/CD 工作流**：查看 `docs/workflow.md`
- **故障排查**：查看 `docs/troubleshooting.md`
- **项目概述**：查看 `README.md`

---

**现在开始手动操作吧！** 🚀

从第一步开始，逐步执行每个命令，观察输出并验证结果。
