# 环境配置指南

本文档提供详细的环境配置步骤，帮助您从零开始搭建完整的 CI/CD 环境。

## 目录

- [安装 kubectl](#安装-kubectl)
- [验证 Kubernetes 集群](#验证-kubernetes-集群)
- [配置华为云 SWR 凭证](#配置华为云-swr-凭证)
- [配置 GitHub SSH 密钥](#配置-github-ssh-密钥)
- [部署 Kubernetes 资源](#部署-kubernetes-资源)

---

## 安装 kubectl

### Windows 环境

kubectl 已经下载到项目目录中，您可以选择以下方式使用：

#### 方式一：直接使用（推荐）

```powershell
# 在项目目录下直接使用
.\kubectl.exe version --client
```

#### 方式二：添加到系统 PATH

```powershell
# 创建 kubectl 目录
$kubectlPath = "C:\kubectl"
New-Item -ItemType Directory -Path $kubectlPath -Force

# 移动 kubectl.exe
Move-Item -Path .\kubectl.exe -Destination $kubectlPath\kubectl.exe

# 添加到系统 PATH
$env:Path += ";$kubectlPath"
[Environment]::SetEnvironmentVariable("Path", $env:Path, [EnvironmentVariableTarget]::User)

# 验证安装
kubectl version --client
```

---

## 验证 Kubernetes 集群

### 检查集群连接

```powershell
# 查看集群信息
.\kubectl.exe cluster-info

# 预期输出：
# Kubernetes control plane is running at https://...
# CoreDNS is running at https://...
```

### 检查已安装的组件

#### 1. Knative Serving

```powershell
# 查看 Knative Serving Pods
.\kubectl.exe get pods -n knative-serving

# 预期输出：所有 Pods 都应该处于 Running 状态
# 关键组件：
# - activator
# - autoscaler
# - controller
# - webhook
```

#### 2. Tekton Pipelines

```powershell
# 查看 Tekton Pipelines Pods
.\kubectl.exe get pods -n tekton-pipelines

# 预期输出：所有 Pods 都应该处于 Running 状态
# 关键组件：
# - tekton-pipelines-controller
# - tekton-pipelines-webhook
```

#### 3. ArgoCD

```powershell
# 查看 ArgoCD Pods
.\kubectl.exe get pods -n argocd

# 预期输出：所有 Pods 都应该处于 Running 状态
# 关键组件：
# - argocd-application-controller
# - argocd-server
# - argocd-repo-server
```

---

## 配置华为云 SWR 凭证

### 准备工作

您需要以下信息（已在项目中提供）：

- **SWR 地址**：`swr.ap-southeast-1.myhuaweicloud.com`
- **用户名**：`ap-southeast-1@HPUAULLMJ7GWLZTVTFA0`
- **密码**：`17fb7b31b1e70618dcb315d8dc2ba767816c14f86b165f306f0d36df985760cf`
- **命名空间**：`knative-xie`

### 创建 Docker Registry Secret

Secret 配置已经在 `k8s/secret-swr.yaml` 中准备好，直接应用即可：

```powershell
# 应用 SWR Secret
.\kubectl.exe apply -f k8s/secret-swr.yaml

# 验证 Secret 创建成功
.\kubectl.exe get secret swr-secret -n default

# 查看 Secret 详情
.\kubectl.exe describe secret swr-secret -n default
```

### 测试镜像拉取（可选）

```powershell
# 使用 debug Pod 测试镜像拉取
.\kubectl.exe run test-pull --image=swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world:latest --image-pull-secrets=swr-secret --restart=Never

# 查看 Pod 状态（应该是 ImagePullBackOff，因为镜像还不存在，这是正常的）
.\kubectl.exe get pod test-pull

# 清理测试 Pod
.\kubectl.exe delete pod test-pull
```

---

## 配置 GitHub SSH 密钥

Tekton 需要使用 SSH 密钥来克隆 GitHub 私有仓库。

### 第一步：生成 SSH 密钥

```powershell
# 生成新的 SSH 密钥（如果还没有）
ssh-keygen -t ed25519 -C "your_email@example.com" -f $env:USERPROFILE\.ssh\id_ed25519_knative

# 按提示操作：
# 1. 提示输入密码时，可以直接回车（不设置密码）
# 2. 密钥会保存到 C:\Users\Administrator\.ssh\id_ed25519_knative
```

### 第二步：添加公钥到 GitHub

```powershell
# 查看公钥内容
Get-Content $env:USERPROFILE\.ssh\id_ed25519_knative.pub

# 复制输出的内容
```

然后：

1. 访问 GitHub：https://github.com/settings/keys
2. 点击 **"New SSH key"**
3. 在 "Title" 输入框填写：`Knative Tekton`
4. 在 "Key" 输入框粘贴刚才复制的公钥内容
5. 点击 **"Add SSH key"**

### 第三步：添加 GitHub 到 known_hosts

```powershell
# 创建 .ssh 目录（如果不存在）
New-Item -ItemType Directory -Path $env:USERPROFILE\.ssh -Force

# 添加 GitHub 到 known_hosts
ssh-keyscan github.com >> $env:USERPROFILE\.ssh\known_hosts
```

### 第四步：创建 Kubernetes Secret

```powershell
# 创建 GitHub SSH Secret
.\kubectl.exe create secret generic github-ssh-secret `
  --from-file=ssh-privatekey=$env:USERPROFILE\.ssh\id_ed25519_knative `
  --namespace=default `
  --type=kubernetes.io/ssh-auth

# 为 Secret 添加注解（告诉 Tekton 这是用于 github.com 的）
.\kubectl.exe annotate secret github-ssh-secret `
  tekton.dev/git-0=github.com `
  --namespace=default

# 验证 Secret 创建成功
.\kubectl.exe get secret github-ssh-secret -n default
.\kubectl.exe describe secret github-ssh-secret -n default
```

### 第五步：测试 SSH 连接（可选）

```powershell
# 测试 SSH 连接到 GitHub
ssh -i $env:USERPROFILE\.ssh\id_ed25519_knative -T git@github.com

# 预期输出：
# Hi xiejiajia01! You've successfully authenticated, but GitHub does not provide shell access.
```

---

## 部署 Kubernetes 资源

### 第一步：创建 Secrets

```powershell
# 创建华为云 SWR Secret（如果还没有创建）
.\kubectl.exe apply -f k8s/secret-swr.yaml

# 验证
.\kubectl.exe get secret swr-secret -n default
.\kubectl.exe get secret github-ssh-secret -n default
.\kubectl.exe get sa tekton-build-sa -n default
```

### 第二步：部署 Tekton Tasks 和 Pipeline

```powershell
# 部署 Tekton Tasks
.\kubectl.exe apply -f tekton/tasks.yaml

# 部署 Tekton Pipeline
.\kubectl.exe apply -f tekton/pipeline.yaml

# 验证部署
.\kubectl.exe get tasks -n default
.\kubectl.exe get pipelines -n default
```

预期输出：

```
NAME                AGE
git-clone           10s
build-and-push      10s

NAME                AGE
build-and-deploy    5s
```

### 第三步：部署 Knative Service

```powershell
# 部署 Knative Service
.\kubectl.exe apply -f knative/service.yaml

# 查看 Service 状态
.\kubectl.exe get ksvc hello-world -n default

# 等待 Service Ready（这可能需要几分钟）
.\kubectl.exe wait --for=condition=Ready ksvc/hello-world -n default --timeout=300s
```

### 第四步：配置 ArgoCD

#### 1. 获取 ArgoCD 管理员密码

```powershell
# 获取初始密码
.\kubectl.exe get secret argocd-initial-admin-secret -n argocd -o jsonpath="{.data.password}" | ForEach-Object { [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($_)) }
```

#### 2. 访问 ArgoCD UI

```powershell
# 端口转发到本地
.\kubectl.exe port-forward svc/argocd-server -n argocd 8080:443

# 打开浏览器访问：https://localhost:8080
# 用户名：admin
# 密码：上一步获取的密码
```

#### 3. 添加 GitHub 仓库到 ArgoCD

在 ArgoCD UI 中：

1. 点击 **Settings** > **Repositories**
2. 点击 **"Connect Repo"**
3. 选择 **"VIA SSH"**
4. 填写：
   - Repository URL: `git@github.com:xiejiajia01/knative-test.git`
   - SSH private key: 粘贴 `$env:USERPROFILE\.ssh\id_ed25519_knative` 的内容
5. 点击 **"Connect"**

或者使用命令行：

```powershell
# 读取私钥内容
$sshKey = Get-Content $env:USERPROFILE\.ssh\id_ed25519_knative -Raw

# 创建 ArgoCD Repository Secret
.\kubectl.exe create secret generic argocd-repo-knative-test `
  --from-literal=sshPrivateKey="$sshKey" `
  --from-literal=url=git@github.com:xiejiajia01/knative-test.git `
  --from-literal=type=git `
  -n argocd
```

#### 4. 部署 ArgoCD Application

```powershell
# 部署 ArgoCD Application
.\kubectl.exe apply -f argocd/application.yaml

# 查看 Application 状态
.\kubectl.exe get application hello-world-app -n argocd

# 查看详细信息
.\kubectl.exe describe application hello-world-app -n argocd
```

---

## 验证配置

### 检查所有资源状态

```powershell
# Secrets
.\kubectl.exe get secrets -n default | Select-String "swr-secret|github-ssh-secret"

# ServiceAccount
.\kubectl.exe get sa tekton-build-sa -n default

# Tekton Resources
.\kubectl.exe get tasks,pipelines -n default

# Knative Service
.\kubectl.exe get ksvc hello-world -n default

# ArgoCD Application
.\kubectl.exe get application hello-world-app -n argocd
```

### 测试完整流程

参考主 README.md 中的[快速开始](#快速开始)部分，执行完整的 CI/CD 流程。

---

## 下一步

环境配置完成后，您可以：

1. **推送代码到 GitHub**（参考 README.md）
2. **触发 Tekton Pipeline**（参考 README.md）
3. **验证 ArgoCD 自动部署**（参考 [workflow.md](workflow.md)）

---

**配置遇到问题？**请参考 [troubleshooting.md](troubleshooting.md) 故障排查指南。
