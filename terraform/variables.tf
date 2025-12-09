# 变量定义

# 华为云区域
variable "region" {
  description = "华为云区域"
  type        = string
  default     = "ap-southeast-1"  # 新加坡
}

# 华为云 Access Key
variable "access_key" {
  description = "华为云 Access Key (AK)"
  type        = string
  sensitive   = true
}

# 华为云 Secret Key
variable "secret_key" {
  description = "华为云 Secret Key (SK)"
  type        = string
  sensitive   = true
}

# 可用区
variable "availability_zone" {
  description = "可用区"
  type        = string
  default     = "ap-southeast-1a"
}

# CCE 集群名称
variable "cluster_name" {
  description = "CCE 集群名称"
  type        = string
  default     = "terraform-cce-cluster"
}

# CCE 集群版本
variable "cluster_version" {
  description = "CCE 集群 Kubernetes 版本"
  type        = string
  default     = "v1.28"  # 根据华为云支持的版本调整
}

# VPC CIDR
variable "vpc_cidr" {
  description = "VPC CIDR 块"
  type        = string
  default     = "192.168.0.0/16"
}

# 子网 CIDR
variable "subnet_cidr" {
  description = "子网 CIDR 块"
  type        = string
  default     = "192.168.1.0/24"
}

# 节点规格
variable "node_flavor" {
  description = "CCE 节点规格"
  type        = string
  default     = "c7.large.2"  # 2核4G
}

# 节点数量
variable "node_count" {
  description = "CCE 节点数量"
  type        = number
  default     = 2
}

# Deployment 名称
variable "deployment_name" {
  description = "Kubernetes Deployment 名称"
  type        = string
  default     = "nginx-deployment"
}

# Deployment 副本数
variable "deployment_replicas" {
  description = "Deployment 副本数"
  type        = number
  default     = 3
}
