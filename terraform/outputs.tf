# 输出配置

# 输出 VPC ID
output "vpc_id" {
  description = "VPC ID"
  value       = huaweicloud_vpc.vpc.id
}

# 输出子网 ID
output "subnet_id" {
  description = "子网 ID"
  value       = huaweicloud_vpc_subnet.subnet.id
}

# 输出 CCE 集群 ID
output "cluster_id" {
  description = "CCE 集群 ID"
  value       = huaweicloud_cce_cluster.cluster.id
}

# 输出 CCE 集群名称
output "cluster_name" {
  description = "CCE 集群名称"
  value       = huaweicloud_cce_cluster.cluster.name
}

# 输出 CCE 集群状态
output "cluster_status" {
  description = "CCE 集群状态"
  value       = huaweicloud_cce_cluster.cluster.status
}

# 输出集群访问地址
output "cluster_endpoint" {
  description = "CCE 集群 API Server 地址"
  value       = huaweicloud_cce_cluster.cluster.certificate_cluster.0.server
  sensitive   = true
}

# 输出节点池 ID
output "node_pool_id" {
  description = "节点池 ID"
  value       = huaweicloud_cce_node_pool.node_pool.id
}

# 输出密钥对名称
output "keypair_name" {
  description = "SSH 密钥对名称"
  value       = huaweicloud_kps_keypair.keypair.name
}

# 输出密钥对私钥（仅在创建时）
output "keypair_private_key" {
  description = "SSH 私钥（保存到安全位置）"
  value       = huaweicloud_kps_keypair.keypair.private_key
  sensitive   = true
}

# 输出 Namespace
output "kubernetes_namespace" {
  description = "Kubernetes Namespace"
  value       = kubernetes_namespace.demo.metadata[0].name
}

# 输出 Deployment 名称
output "deployment_name" {
  description = "Deployment 名称"
  value       = kubernetes_deployment.nginx.metadata[0].name
}

# 输出 Service 名称和 LoadBalancer IP
output "service_name" {
  description = "Service 名称"
  value       = kubernetes_service.nginx.metadata[0].name
}

output "service_loadbalancer_ip" {
  description = "Service LoadBalancer 外部 IP（创建后显示）"
  value       = try(kubernetes_service.nginx.status[0].load_balancer[0].ingress[0].ip, "Pending...")
}

# 输出 Kubeconfig 获取命令
output "kubeconfig_command" {
  description = "获取 kubeconfig 的命令"
  value       = "华为云控制台 CCE -> 集群 -> ${var.cluster_name} -> kubectl 配置"
}
