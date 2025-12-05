# 故障排查指南

本文档列出了常见问题和解决方案，帮助您快速诊断和修复问题。

## 目录

- [kubectl 相关问题](#kubectl-相关问题)
- [Kubernetes 集群问题](#kubernetes-集群问题)
- [镜像拉取问题](#镜像拉取问题)
- [Tekton Pipeline 问题](#tekton-pipeline-问题)
- [Knative Service 问题](#knative-service-问题)
- [ArgoCD 同步问题](#argocd-同步问题)
- [网络和访问问题](#网络和访问问题)

---

## kubectl 相关问题

### 问题 1: kubectl 命令找不到

**症状**：

```
kubectl : 无法将"kubectl"项识别为 cmdlet、函数、脚本文件或可运行程序的名称。
```

**解决方案**：

```powershell
# 使用项目目录中的 kubectl.exe
cd c:\Users\Administrator\Desktop\knative
.\kubectl.exe version --client

# 或者添加到 PATH（参考 setup-guide.md）
```

---

### 问题 2: 集群连接失败

**症状**：

```
Unable to connect to the server: dial tcp: lookup kubernetes.default.svc on ...: no such host
```

**解决方案**：

```powershell
# 检查 kubeconfig 文件
$env:KUBECONFIG
# 或
Get-Content $env:USERPROFILE\.kube\config

# 验证配置
.\kubectl.exe config view

# 检查当前上下文
.\kubectl.exe config current-context

# 切换上下文（如果有多个集群）
.\kubectl.exe config use-context <context-name>
```

---

## Kubernetes 集群问题

### 问题 3: 权限不足

**症状**：

```
Error from server (Forbidden): pods is forbidden: User "xxx" cannot list resource "pods"
```

**解决方案**：

```powershell
# 检查当前用户权限
.\kubectl.exe auth can-i list pods --all-namespaces

# 如果返回 "no"，需要联系集群管理员授予权限

# 检查 ServiceAccount 权限
.\kubectl.exe auth can-i list pods --as=system:serviceaccount:default:tekton-build-sa
```

---

### 问题 4: 组件未安装或未运行

**症状**：

```
error: the server doesn't have a resource type "services.serving.knative.dev"
```

**解决方案**：

```powershell
# 检查 Knative Serving
.\kubectl.exe get pods -n knative-serving

# 检查 Tekton Pipelines
.\kubectl.exe get pods -n tekton-pipelines

# 检查 ArgoCD
.\kubectl.exe get pods -n argocd

# 如果组件未安装，请参考官方文档安装：
# Knative: https://knative.dev/docs/install/
# Tekton: https://tekton.dev/docs/installation/
# ArgoCD: https://argo-cd.readthedocs.io/en/stable/getting_started/
```

---

## 镜像拉取问题

### 问题 5: ImagePullBackOff 错误

**症状**：

```powershell
.\kubectl.exe get pods
# NAME                                          READY   STATUS             RESTARTS   AGE
# hello-world-00001-deployment-xxxxx            0/1     ImagePullBackOff   0          1m
```

**诊断**：

```powershell
# 查看 Pod 详情
.\kubectl.exe describe pod <pod-name>

# 查看事件
.\kubectl.exe get events --sort-by=.metadata.creationTimestamp
```

**常见原因和解决方案**：

#### 原因 1: 镜像不存在

```
Failed to pull image "swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest": 
rpc error: code = NotFound desc = failed to pull and unpack image: not found
```

**解决方案**：

```powershell
# 确认镜像已经构建并推送
# 检查 Tekton PipelineRun 是否成功
.\kubectl.exe get pipelinerun

# 手动推送镜像测试
docker login -u ap-southeast-1@HPUAULLMJ7GWLZTVTFA0 -p 17fb7b31b1e70618dcb315d8dc2ba767816c14f86b165f306f0d36df985760cf swr.ap-southeast-1.myhuaweicloud.com

docker build -t swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest .
docker push swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest
```

#### 原因 2: 凭证错误

```
Failed to pull image: ... unauthorized: authentication required
```

**解决方案**：

```powershell
# 检查 Secret 是否存在
.\kubectl.exe get secret swr-secret -n default

# 检查 Secret 内容
.\kubectl.exe get secret swr-secret -n default -o jsonpath='{.data.\.dockerconfigjson}' | ForEach-Object { [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($_)) }

# 重新创建 Secret
.\kubectl.exe delete secret swr-secret -n default
.\kubectl.exe apply -f k8s/secret-swr.yaml

# 验证凭证（在本地测试）
docker login -u ap-southeast-1@HPUAULLMJ7GWLZTVTFA0 -p 17fb7b31b1e70618dcb315d8dc2ba767816c14f86b165f306f0d36df985760cf swr.ap-southeast-1.myhuaweicloud.com
```

#### 原因 3: imagePullSecrets 未配置

**解决方案**：

```powershell
# 检查 Knative Service 配置
.\kubectl.exe get ksvc hello-world -o yaml | Select-String "imagePullSecrets"

# 应该包含：
# imagePullSecrets:
# - name: swr-secret

# 如果缺失，更新 knative/service.yaml
```

---

## Tekton Pipeline 问题

### 问题 6: PipelineRun 失败

**诊断**：

```powershell
# 查看 PipelineRun 状态
.\kubectl.exe get pipelinerun

# 查看详细信息
.\kubectl.exe describe pipelinerun <pipelinerun-name>

# 查看 Pod 日志
.\kubectl.exe logs <pipelinerun-pod-name> -c step-<step-name>
```

---

### 问题 7: Git 克隆失败

**症状**：

```
fatal: Could not read from remote repository.
Please make sure you have the correct access rights and the repository exists.
```

**解决方案**：

```powershell
# 检查 GitHub SSH Secret
.\kubectl.exe get secret github-ssh-secret -n default

# 测试 SSH 连接
ssh -i $env:USERPROFILE\.ssh\id_ed25519_knative -T git@github.com

# 应该输出：
# Hi xiejiajia01! You've successfully authenticated...

# 重新创建 Secret
.\kubectl.exe delete secret github-ssh-secret -n default
.\kubectl.exe create secret generic github-ssh-secret `
  --from-file=ssh-privatekey=$env:USERPROFILE\.ssh\id_ed25519_knative `
  --namespace=default `
  --type=kubernetes.io/ssh-auth

# 添加注解
.\kubectl.exe annotate secret github-ssh-secret tekton.dev/git-0=github.com --namespace=default
```

---

### 问题 8: Kaniko 构建失败

**症状**：

```
error building image: error building stage: failed to execute command: ...
```

**常见原因**：

1. **Dockerfile 语法错误**

```powershell
# 本地验证 Dockerfile
docker build -t test .
```

2. **推送权限问题**

```powershell
# 检查 ServiceAccount 是否关联了 swr-secret
.\kubectl.exe get sa tekton-build-sa -o yaml

# 应该包含：
# secrets:
# - name: swr-secret
```

3. **网络问题**

```powershell
# 检查集群是否可以访问外网
.\kubectl.exe run test-curl --image=curlimages/curl --rm -it --restart=Never -- curl -I https://www.google.com
```

---

## Knative Service 问题

### 问题 9: Knative Service 未就绪

**症状**：

```powershell
.\kubectl.exe get ksvc hello-world
# NAME          URL                                       READY   REASON
# hello-world   http://hello-world.default.knative.com    False   RevisionFailed
```

**诊断**：

```powershell
# 查看详细信息
.\kubectl.exe describe ksvc hello-world

# 查看 Revision
.\kubectl.exe get revisions

# 查看 Revision 详情
.\kubectl.exe describe revision <revision-name>

# 查看 Pod 日志
.\kubectl.exe logs -l serving.knative.dev/service=hello-world -c user-container
```

**常见原因**：

1. **镜像拉取失败**（参考问题 5）

2. **应用启动失败**

```powershell
# 检查应用日志
.\kubectl.exe logs -l serving.knative.dev/service=hello-world -c user-container

# 常见错误：
# - 端口不匹配（应用监听 8080，配置的也应该是 8080）
# - 健康检查失败
```

3. **健康检查配置错误**

```yaml
# 检查 knative/service.yaml 中的健康检查
livenessProbe:
  httpGet:
    path: /health  # 确保应用有这个端点
    port: 8080
readinessProbe:
  httpGet:
    path: /ready   # 确保应用有这个端点
    port: 8080
```

---

### 问题 10: Knative Service 缩容到零后无法访问

**症状**：

```
curl: (7) Failed to connect to hello-world.default.knative.com port 80: Connection refused
```

**这是正常行为！** Knative 会在无流量时缩容到零。

**解决方案**：

```powershell
# 发送请求触发冷启动
curl <knative-service-url>

# 第一次请求会慢一些（3-10 秒），等待 Pod 启动

# 观察 Pod 启动
.\kubectl.exe get pods -l serving.knative.dev/service=hello-world -w
```

---

## ArgoCD 同步问题

### 问题 11: ArgoCD Application 未同步

**症状**：

```powershell
.\kubectl.exe get application hello-world-app -n argocd
# NAME              SYNC STATUS   HEALTH STATUS
# hello-world-app   OutOfSync     Progressing
```

**诊断**：

```powershell
# 查看详细信息
.\kubectl.exe describe application hello-world-app -n argocd

# 查看 ArgoCD 日志
.\kubectl.exe logs -n argocd -l app.kubernetes.io/name=argocd-application-controller
```

**解决方案**：

```powershell
# 手动触发同步
.\kubectl.exe -n argocd patch app hello-world-app --type json -p='[{"op": "replace", "path": "/operation", "value": {"sync": {}}}]'

# 或者在 ArgoCD UI 中点击 "Sync" 按钮
```

---

### 问题 12: ArgoCD 无法访问 GitHub

**症状**：

```
failed to checkout: authentication required
```

**解决方案**：

```powershell
# 检查 ArgoCD 仓库配置
.\kubectl.exe get secret -n argocd | Select-String "repo"

# 在 ArgoCD UI 中重新配置仓库：
# Settings > Repositories > Connect Repo
# 使用 SSH 方式，粘贴私钥

# 或使用命令行
$sshKey = Get-Content $env:USERPROFILE\.ssh\id_ed25519_knative -Raw

.\kubectl.exe create secret generic argocd-repo-knative-test `
  --from-literal=sshPrivateKey="$sshKey" `
  --from-literal=url=git@github.com:xiejiajia01/knative-test.git `
  --from-literal=type=git `
  -n argocd `
  --dry-run=client -o yaml | .\kubectl.exe apply -f -
```

---

## 网络和访问问题

### 问题 13: 无法访问 Knative Service

**诊断步骤**：

```powershell
# 1. 检查 Service 是否 Ready
.\kubectl.exe get ksvc hello-world

# 2. 检查 Ingress
.\kubectl.exe get ingress -n default

# 3. 检查 Knative Ingress Controller（通常是 Kourier 或 Istio）
.\kubectl.exe get pods -n knative-serving -l app=kourier

# 4. 获取 LoadBalancer IP
.\kubectl.exe get svc -n knative-serving kourier -o jsonpath='{.status.loadBalancer.ingress[0].ip}'
```

**解决方案：使用端口转发**

```powershell
# 端口转发到 Knative Ingress
.\kubectl.exe port-forward -n knative-serving svc/kourier 8080:80

# 发送请求（添加 Host 头）
$host = (.\kubectl.exe get ksvc hello-world -o jsonpath='{.status.url}' | ForEach-Object { ([System.Uri]$_).Host })
curl -H "Host: $host" http://localhost:8080
```

---

### 问题 14: DNS 解析失败

**症状**：

```
curl: (6) Could not resolve host: hello-world.default.knative.com
```

**解决方案**：

使用 **Magic DNS**（如果没有真实 DNS）：

```yaml
# 配置 Knative 使用 sslip.io
# 编辑 ConfigMap
kubectl edit configmap config-domain -n knative-serving

# 添加：
data:
  <your-ingress-ip>.sslip.io: ""
```

或使用 `/etc/hosts` 文件（Windows: `C:\Windows\System32\drivers\etc\hosts`）：

```
<ingress-ip>  hello-world.default.knative.com
```

---

## 常用调试命令

```powershell
# 查看所有资源
.\kubectl.exe get all -n default

# 查看事件
.\kubectl.exe get events --sort-by=.metadata.creationTimestamp -n default

# 查看日志
.\kubectl.exe logs <pod-name> -c <container-name> -f

# 进入容器
.\kubectl.exe exec -it <pod-name> -- /bin/sh

# 描述资源
.\kubectl.exe describe <resource-type> <resource-name>

# 查看 YAML 配置
.\kubectl.exe get <resource-type> <resource-name> -o yaml

# 删除并重新创建资源
.\kubectl.exe delete <resource-type> <resource-name>
.\kubectl.exe apply -f <config-file.yaml>
```

---

## 获取帮助

如果问题仍未解决：

1. **查看官方文档**：
   - [Knative Troubleshooting](https://knative.dev/docs/serving/troubleshooting/)
   - [Tekton Troubleshooting](https://tekton.dev/docs/pipelines/troubleshooting/)
   - [ArgoCD FAQ](https://argo-cd.readthedocs.io/en/stable/faq/)

2. **社区支持**：
   - Knative Slack
   - Tekton Slack
   - ArgoCD Discord

3. **GitHub Issues**：
   - 项目地址：https://github.com/xiejiajia01/knative-test

---

**调试技巧**：从下往上排查（Pod → Service → Ingress → DNS），逐层验证！ 🔍
