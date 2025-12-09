# VPC 和网络资源

# 创建 VPC
resource "huaweicloud_vpc" "vpc" {
  name = "${var.cluster_name}-vpc"
  cidr = var.vpc_cidr

  tags = {
    Name        = "${var.cluster_name}-vpc"
    Environment = "terraform-demo"
    ManagedBy   = "terraform"
  }
}

# 创建子网
resource "huaweicloud_vpc_subnet" "subnet" {
  name              = "${var.cluster_name}-subnet"
  cidr              = var.subnet_cidr
  gateway_ip        = cidrhost(var.subnet_cidr, 1)
  vpc_id            = huaweicloud_vpc.vpc.id
  availability_zone = var.availability_zone

  tags = {
    Name        = "${var.cluster_name}-subnet"
    Environment = "terraform-demo"
    ManagedBy   = "terraform"
  }
}
