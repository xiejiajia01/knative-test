# Terraform 华为云 CCE 集群 + Deployment 案例

使用 Terraform 自动化创建华为云 CCE 集群并部署 Kubernetes Deployment。

---

## 📋 项目说明

本案例演示如何使用 Terraform 完成以下任务：

1. **创建华为云 CCE 集群**
   - VPC 和子网
   - CCE 集群（Kubernetes）
   - 节点池（2 个节点）
   - SSH 密钥对

2. **在集群中创建 Deployment**
   - Namespace
   - Nginx Deployment（3 副本）
   - LoadBalancer Service

---

## 🏗️ 架构图

```
华为云 Region (ap-southeast-1)
  ├─ VPC (192.168.0.0/16)
  │  └─ Subnet (192.168.1.0/24)
  │
  ├─ CCE 集群 (Kubernetes v1.28)
  │  └─ 节点池
  │     ├─ Node 1 (c7.large.2 - 2核4G)
  │     └─ Node 2 (c7.large.2 - 2核4G)
  │
  └─ Kubernetes 资源
     ├─ Namespace: terraform-demo
     ├─ Deployment: nginx-deployment (3 replicas)
     └─ Service: LoadBalancer (ELB)
```

---

## 📁 文件结构

```
terraform/
├── README.md                      # 本文档
├── .gitignore                     # Git 忽略文件
├── provider.tf                    # Provider 配置
├── variables.tf                   # 变量定义
├── terraform.tfvars.example       # 变量值示例
├── network.tf                     # VPC 和子网
├── cce.tf                         # CCE 集群和节点池
├── deployment.tf                  # Kubernetes Deployment
└── outputs.tf                     # 输出配置
```

---

## 🚀 快速开始

### 前置要求

1. **Terraform 安装**
   ```powershell
   # 检查版本
   terraform version
   
   # 如未安装，从官网下载：https://www.terraform.io/downloads
   ```

2. **华为云账号**
   - 注册华为云账号
   - 创建 IAM 用户并获取 AK/SK
   - 确保有 CCE、VPC、ELB 等权限

3. **华为云 AK/SK**
   - 访问：华为云控制台 → 我的凭证 → 访问密钥
   - 创建访问密钥（AK/SK）
   - **妥善保管，不要泄露！**

---

## 📝 使用步骤

### 步骤 1：配置变量

复制示例文件并填入您的凭证：

```powershell
# 复制示例文件
Copy-Item terraform.tfvars.example terraform.tfvars

# 编辑 terraform.tfvars
notepad terraform.tfvars
```

填入您的华为云 AK/SK：

```hcl
access_key = "your-actual-access-key"
secret_key = "your-actual-secret-key"

# 其他配置可保持默认或按需修改
region            = "ap-southeast-1"
availability_zone = "ap-southeast-1a"
cluster_name      = "my-cce-cluster"
node_count        = 2
```

### 步骤 2：初始化 Terraform

```powershell
# 进入 terraform 目录
cd terraform

# 初始化 Terraform（下载 Provider 插件）
terraform init
```

### 步骤 3：验证配置

```powershell
# 验证配置文件语法
terraform validate

# 格式化代码
terraform fmt

# 查看执行计划
terraform plan
```

### 步骤 4：创建资源

```powershell
# 应用配置（创建资源）
terraform apply

# 输入 'yes' 确认
```

**预计耗时：** 10-15 分钟（CCE 集群创建需要时间）

### 步骤 5：查看输出

```powershell
# 查看所有输出
terraform output

# 查看特定输出
terraform output cluster_name
terraform output service_loadbalancer_ip

# 查看敏感输出
terraform output -raw keypair_private_key > ssh-key.pem
```

---

## 🔍 验证部署

### 1. 获取 Kubeconfig

**方式一：通过华为云控制台**
1. 登录华为云控制台
2. 进入 CCE → 集群管理
3. 点击集群名称 → kubectl 配置
4. 下载 kubeconfig 文件

**方式二：使用华为云 CLI**
```powershell
# 安装华为云 CLI（如未安装）
pip install huaweicloudcli

# 配置认证
hcloud configure

# 获取 kubeconfig
hcloud cce cluster kubeconfig --cluster-id <cluster-id>
```

### 2. 连接集群

```powershell
# 设置 KUBECONFIG 环境变量
$env:KUBECONFIG = "C:\path\to\kubeconfig.yaml"

# 或复制到默认位置
#Copy-Item kubeconfig.yaml $env:USERPROFILE\.kube\config

# 验证连接
kubectl cluster-info
kubectl get nodes
```

### 3. 查看 Deployment

```powershell
# 查看 Namespace
kubectl get ns

# 查看 Deployment
kubectl get deployment -n terraform-demo

# 查看 Pods
kubectl get pods -n terraform-demo

# 查看 Service
kubectl get svc -n terraform-demo
```

### 4. 访问应用

```powershell
# 获取 LoadBalancer IP
$LB_IP = terraform output -raw service_loadbalancer_ip

# 访问 Nginx
curl http://$LB_IP
```

---

## 🔧 常用操作

### 查看资源状态

```powershell
# 查看当前状态
terraform show

# 查看资源列表
terraform state list

# 查看特定资源
terraform state show huaweicloud_cce_cluster.cluster
```

### 更新配置

```powershell
# 修改 terraform.tfvars 或 *.tf 文件

# 查看变更
terraform plan

# 应用变更
terraform apply
```

### 扩容节点

```powershell
# 修改 terraform.tfvars
# node_count = 3  # 从 2 改为 3

# 应用变更
terraform apply
```

### 销毁资源

```powershell
# 删除所有资源
terraform destroy

# 输入 'yes' 确认
```

**⚠️ 警告：** 此操作会删除所有创建的资源，包括 CCE 集群、VPC 等，无法恢复！

---

## 💰 成本估算

**华为云资源费用（新加坡区域）：**

| 资源 | 规格 | 数量 | 预估费用/月 |
|------|------|------|------------|
| CCE 集群 | s1.small | 1 | ¥0（免费） |
| ECS 节点 | c7.large.2 (2核4G) | 2 | ¥200-300 |
| EVS 磁盘 | SSD 50G + 100G | 2 | ¥100-150 |
| ELB 负载均衡器 | 共享型 | 1 | ¥50-80 |
| 网络流量 | 按实际使用 | - | ¥20-50 |
| **总计** | - | - | **¥370-580/月** |

**节省成本建议：**
- 使用按需计费（测试环境）
- 完成测试后及时 `terraform destroy`
- 选择合适的节点规格
- 使用华为云免费额度（新用户）

---

## 📚 配置说明

### 可自定义的变量

在 `terraform.tfvars` 中可修改：

```hcl
# 区域（支付的区域）
region = "ap-southeast-1"  # 新加坡
# region = "cn-north-4"    # 北京4
# region = "cn-south-1"    # 广州

# 集群配置
cluster_name    = "my-cluster"
cluster_version = "v1.28"  # v1.25, v1.27, v1.28

# 节点配置
node_flavor = "c7.large.2"   # 2核4G
# node_flavor = "c7.xlarge.2" # 4核8G
# node_flavor = "c7.2xlarge.2" # 8核16G

node_count = 2  # 节点数量

# Deployment 配置
deployment_replicas = 3  # Pod 副本数
```

### 支持的 Kubernetes 版本

查看华为云支持的版本：
```powershell
# 通过华为云控制台查看
# CCE → 创建集群 → 查看可用版本
```

---

## 🐛 故障排查

### 问题 1：terraform init 失败

**错误：** `Error: Failed to download provider`

**解决：**
```powershell
# 配置国内镜像源
$env:TF_CLI_CONFIG_FILE = "$env:APPDATA\terraform.rc"

# 创建配置文件
@"
provider_installation {
  network_mirror {
    url = "https://mirrors.tuna.tsinghua.edu.cn/terraform/"
  }
}
"@ | Out-File -FilePath $env:TF_CLI_CONFIG_FILE
```

### 问题 2：认证失败

**错误：** `Error: authentication failed`

**检查：**
- AK/SK 是否正确
- IAM 用户是否有足够权限
- 区域是否正确

### 问题 3：集群创建失败

**错误：** `Error: error creating CCE cluster`

**可能原因：**
- 配额不足（检查 CCE、ECS 配额）
- 规格不支持（检查区域支持的节点规格）
- VPC/子网 CIDR 冲突

### 问题 4：Deployment 创建失败

**错误：** `Error: Kubernetes cluster unreachable`

**解决：**
- 等待集群完全就绪（查看华为云控制台状态）
- 检查节点池是否创建成功
- 重新执行 `terraform apply`

---

## 🔒 安全建议

1. **保护 AK/SK**
   - ✅ 使用 `terraform.tfvars`（已在 .gitignore 中）
   - ✅ 不要提交 `terraform.tfvars` 到 Git
   - ✅ 定期轮换密钥

2. **保护 SSH 私钥**
   ```powershell
   # 保存私钥
   terraform output -raw keypair_private_key > ssh-key.pem
   
   # 设置权限（仅限所有者）
   icacls ssh-key.pem /inheritance:r /grant:r "$env:USERNAME:F"
   ```

3. **保护 Terraform State**
   - State 文件包含敏感信息
   - 生产环境使用远程 backend（如华为云 OBS）
   - 加密存储

4. **网络安全**
   - 配置安全组限制访问
   - 使用私有网络
   - 启用 VPC 流日志

---

## 📖 参考资料

- [Terraform 官方文档](https://www.terraform.io/docs)
- [华为云 Terraform Provider](https://registry.terraform.io/providers/huaweicloud/huaweicloud/latest/docs)
- [CCE 文档](https://support.huaweicloud.com/cce/index.html)
- [Kubernetes 文档](https://kubernetes.io/docs/)

---

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

## 📄 许可证

本案例仅供学习和参考使用。

---

**创建时间：** 2025-12-08  
**Terraform 版本：** >= 1.0.0  
**华为云 Provider 版本：** ~> 1.60.0
