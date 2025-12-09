# Terraform 配置：华为云 CCE 集群 + Deployment

# 配置华为云 Provider
terraform {
  required_providers {
    huaweicloud = {
      source  = "huaweicloud/huaweicloud"
      version = "~> 1.60.0"
    }
  }
  required_version = ">= 1.0.0"
}

# 华为云认证配置
provider "huaweicloud" {
  region     = var.region
  access_key = var.access_key  # 华为云 AK
  secret_key = var.secret_key  # 华为云 SK
}
