# GitHub Webhook + Tekton Triggers 自动化指南

实现代码推送自动触发 Tekton Pipeline 构建。

---

## 📋 概述

**目标：** 当代码推送到 GitHub 时，自动触发 Tekton Pipeline 构建镜像。

**工作原理：**
```
GitHub Push → GitHub Webhook → Tekton EventListener → TriggerBinding/TriggerTemplate → 创建 PipelineRun
```

---

## 🔧 所需组件

### 1. Tekton Triggers（需要安装）

检查是否已安装：
```powershell
.\kubectl.exe get pods -n tekton-pipelines | Select-String "triggers"
```

如果未安装，执行：
```powershell
# 安装 Tekton Triggers
.\kubectl.exe apply -f https://storage.googleapis.com/tekton-releases/triggers/latest/release.yaml
.\kubectl.exe apply -f https://storage.googleapis.com/tekton-releases/triggers/latest/interceptors.yaml
```

### 2. 组件说明

| 组件 | 作用 |
|------|------|
| **EventListener** | 接收 GitHub Webhook 请求 |
| **TriggerBinding** | 从 Webhook 提取参数（分支、提交 SHA 等） |
| **TriggerTemplate** | 定义如何创建 PipelineRun |
| **Interceptor** | 验证和过滤 Webhook 请求 |

---

## 📝 配置步骤

### 第一步：创建 TriggerBinding

提取 GitHub Webhook 中的参数：

```yaml
# tekton/triggerbinding.yaml
apiVersion: triggers.tekton.dev/v1beta1
kind: TriggerBinding
metadata:
  name: github-push-binding
  namespace: default
spec:
  params:
    # Git 仓库 URL
    - name: git-url
      value: $(body.repository.clone_url)
    
    # 分支名（去掉 refs/heads/ 前缀）
    - name: git-revision
      value: $(body.ref)
    
    # 提交 SHA
    - name: git-commit-sha
      value: $(body.after)
    
    # 仓库名
    - name: repo-name
      value: $(body.repository.name)
```

### 第二步：创建 TriggerTemplate

定义如何创建 PipelineRun：

```yaml
# tekton/triggertemplate.yaml
apiVersion: triggers.tekton.dev/v1beta1
kind: TriggerTemplate
metadata:
  name: github-push-template
  namespace: default
spec:
  params:
    - name: git-url
      description: Git 仓库 URL
    - name: git-revision
      description: Git 分支或提交
    - name: git-commit-sha
      description: 提交 SHA
    - name: repo-name
      description: 仓库名
  
  resourcetemplates:
    # 创建 PipelineRun
    - apiVersion: tekton.dev/v1beta1
      kind: PipelineRun
      metadata:
        # 使用提交 SHA 生成唯一名称
        generateName: github-push-
        namespace: default
        labels:
          tekton.dev/pipeline: build-and-deploy
          trigger-type: github-push
          commit-sha: $(tt.params.git-commit-sha)
      spec:
        pipelineRef:
          name: build-and-deploy
        params:
          - name: git-url
            value: $(tt.params.git-url)
          # 提取分支名（去掉 refs/heads/）
          - name: git-revision
            value: $(tt.params.git-revision)
          - name: image-name
            value: swr.ap-southeast-1.myhuaweicloud.com/knative-xie/hello-world
          - name: image-tag
            # 使用提交 SHA 前 7 位作为标签
            value: $(tt.params.git-commit-sha)
        workspaces:
          - name: shared-workspace
            volumeClaimTemplate:
              spec:
                accessModes:
                  - ReadWriteOnce
                resources:
                  requests:
                    storage: 10Gi
                storageClassName: csi-disk
        serviceAccountName: tekton-build-sa
```

### 第三步：创建 Trigger

连接 TriggerBinding 和 TriggerTemplate：

```yaml
# tekton/trigger.yaml
apiVersion: triggers.tekton.dev/v1beta1
kind: Trigger
metadata:
  name: github-push-trigger
  namespace: default
spec:
  # 验证来自 GitHub 的请求
  interceptors:
    - name: "github-验证"
      ref:
        name: "github"
      params:
        - name: "secretRef"
          value:
            secretName: github-webhook-secret
            secretKey: secret
        - name: "eventTypes"
          value: ["push"]
    
    # 过滤：只处理 main 分支的推送
    - name: "cel-过滤器"
      ref:
        name: "cel"
      params:
        - name: "filter"
          value: "body.ref == 'refs/heads/main'"
  
  bindings:
    - ref: github-push-binding
  
  template:
    ref: github-push-template
```

### 第四步：创建 EventListener

接收 Webhook 请求的入口：

```yaml
# tekton/eventlistener.yaml
apiVersion: triggers.tekton.dev/v1beta1
kind: EventListener
metadata:
  name: github-listener
  namespace: default
spec:
  serviceAccountName: tekton-triggers-sa
  triggers:
    - triggerRef: github-push-trigger
---
# 创建 ServiceAccount
apiVersion: v1
kind: ServiceAccount
metadata:
  name: tekton-triggers-sa
  namespace: default
---
# 授权 ServiceAccount 创建 PipelineRun
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: tekton-triggers-role
  namespace: default
rules:
  - apiGroups: ["tekton.dev"]
    resources: ["pipelineruns", "pipelineresources"]
    verbs: ["create", "get", "list"]
  - apiGroups: [""]
    resources: ["configmaps", "secrets"]
    verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: tekton-triggers-binding
  namespace: default
subjects:
  - kind: ServiceAccount
    name: tekton-triggers-sa
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: tekton-triggers-role
```

### 第五步：创建 GitHub Webhook Secret

```yaml
# tekton/github-webhook-secret.yaml
apiVersion: v1
kind: Secret
metadata:
  name: github-webhook-secret
  namespace: default
type: Opaque
stringData:
  # 设置一个强密码，用于验证 GitHub Webhook
  secret: "your-secure-webhook-secret-here-change-me"
```

### 第六步：暴露 EventListener 服务

```yaml
# tekton/eventlistener-ingress.yaml
apiVersion: v1
kind: Service
metadata:
  name: el-github-listener
  namespace: default
spec:
  type: LoadBalancer  # 或 NodePort
  ports:
    - port: 8080
      targetPort: 8080
      protocol: TCP
  selector:
    eventlistener: github-listener
```

---

## 🚀 部署配置

### 1. 创建所有资源

```powershell
# 创建 Secret
.\kubectl.exe apply -f tekton/github-webhook-secret.yaml

# 创建 TriggerBinding
.\kubectl.exe apply -f tekton/triggerbinding.yaml

# 创建 TriggerTemplate
.\kubectl.exe apply -f tekton/triggertemplate.yaml

# 创建 Trigger
.\kubectl.exe apply -f tekton/trigger.yaml

# 创建 EventListener
.\kubectl.exe apply -f tekton/eventlistener.yaml
```

### 2. 获取 EventListener URL

```powershell
# 查看 Service
.\kubectl.exe get svc -l eventlistener=github-listener

# 获取外部 IP（LoadBalancer）
.\kubectl.exe get svc el-github-listener -o jsonpath='{.status.loadBalancer.ingress[0].ip}'

# 或使用端口转发（测试用）
.\kubectl.exe port-forward svc/el-github-listener 8080:8080
```

您的 Webhook URL 将是：
```
http://<EXTERNAL-IP>:8080
# 或测试时：http://localhost:8080
```

---

## 🔗 配置 GitHub Webhook

### 1. 访问 GitHub 仓库设置

1. 打开：https://github.com/xiejiajia01/knative-test
2. 点击 **Settings** → **Webhooks** → **Add webhook**

### 2. 配置 Webhook

| 字段 | 值 |
|------|-----|
| **Payload URL** | `http://<EXTERNAL-IP>:8080` |
| **Content type** | `application/json` |
| **Secret** | `your-secure-webhook-secret-here-change-me` |
| **Which events?** | 选择 "Just the push event" |
| **Active** | ✅ 勾选 |

### 3. 保存并测试

点击 **Add webhook**，GitHub 会发送一个测试请求。

---

## ✅ 验证配置

### 1. 查看 EventListener 日志

```powershell
.\kubectl.exe logs -l eventlistener=github-listener -f
```

### 2. 测试推送

```powershell
# 修改代码
echo "test" >> test.txt

# 提交推送
git add test.txt
git commit -m "Test: Trigger webhook"
git push origin main
```

### 3. 验证自动创建的 PipelineRun

```powershell
# 应该看到新的 PipelineRun
.\kubectl.exe get pipelinerun

# 查看日志
.\kubectl.exe logs -l tekton.dev/pipeline=build-and-deploy -f
```

---

## 🎯 工作流程图

```
┌─────────────┐
│  开发者      │
│  修改代码    │
└──────┬──────┘
       │
       │ git push
       ▼
┌─────────────────┐
│  GitHub 仓库     │
└──────┬──────────┘
       │
       │ Webhook POST
       ▼
┌─────────────────────────┐
│  Tekton EventListener   │ ← 监听 :8080
│  (Kubernetes Service)   │
└──────┬──────────────────┘
       │
       │ 触发
       ▼
┌─────────────────┐
│  Interceptor    │
│  验证 + 过滤     │
└──────┬──────────┘
       │
       │ 通过验证
       ▼
┌─────────────────┐
│ TriggerBinding  │
│ 提取参数         │
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│ TriggerTemplate │
│ 创建 PipelineRun│
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│  Pipeline 执行  │
│  1. Git Clone   │
│  2. 构建镜像    │
│  3. 推送到 SWR  │
└──────┬──────────┘
       │
       ▼
┌─────────────────┐
│  镜像已更新      │
└─────────────────┘
```

---

## 🔍 故障排查

### 问题：Webhook 未触发

**检查：**
```powershell
# 1. EventListener 是否运行
.\kubectl.exe get pods -l eventlistener=github-listener

# 2. Service 是否正常
.\kubectl.exe get svc el-github-listener

# 3. 查看 EventListener 日志
.\kubectl.exe logs -l eventlistener=github-listener
```

### 问题：Webhook 返回 401/403

**原因：** Secret 不匹配

**解决：**
```powershell
# 检查 Secret
.\kubectl.exe get secret github-webhook-secret -o jsonpath='{.data.secret}' | base64 -d

# 确保与 GitHub 配置的 Secret 一致
```

### 问题：只触发但不创建 PipelineRun

**检查：**
```powershell
# 查看 Trigger 日志
.\kubectl.exe logs -l eventlistener=github-listener --tail=50

# 检查 ServiceAccount 权限
.\kubectl.exe auth can-i create pipelineruns --as=system:serviceaccount:default:tekton-triggers-sa
```

---

## 💡 最佳实践

### 1. 使用提交 SHA 作为镜像标签

```yaml
# 好处：每个提交对应唯一镜像，可追溯
image-tag: $(tt.params.git-commit-sha)
```

### 2. 过滤不必要的触发

```yaml
# 只处理特定分支
filter: "body.ref == 'refs/heads/main'"

# 忽略特定文件变更（需要额外配置）
filter: "!body.commits.exists(c, c.modified.exists(f, f.startsWith('docs/')))"
```

### 3. 添加通知

可以在 Pipeline 中添加通知步骤，构建完成后发送钉钉/企业微信通知。

### 4. 安全建议

- ✅ 使用强 Secret
- ✅ 限制 EventListener 的网络访问
- ✅ 定期轮换 Webhook Secret
- ✅ 使用 HTTPS（生产环境）

---

## 📚 参考资料

- [Tekton Triggers 官方文档](https://tekton.dev/docs/triggers/)
- [GitHub Webhooks 文档](https://docs.github.com/en/webhooks)
- [CEL 过滤器语法](https://github.com/google/cel-spec)

---

**配置完成后，您的 CI/CD 将完全自动化！** 🎉

每次 `git push` 都会自动触发构建，无需手动操作。
