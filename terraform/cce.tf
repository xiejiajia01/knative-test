# CCE 集群配置

# 创建 CCE 集群
resource "huaweicloud_cce_cluster" "cluster" {
  name                   = var.cluster_name
  flavor_id              = "cce.s1.small"  # 小规模集群
  vpc_id                 = huaweicloud_vpc.vpc.id
  subnet_id              = huaweicloud_vpc_subnet.subnet.id
  container_network_type = "overlay_l2"  # 容器网络类型
  
  # 集群版本
  cluster_version = var.cluster_version
  
  # 集群类型：VirtualMachine（虚拟机集群）
  cluster_type = "VirtualMachine"
  
  # 高可用配置（可选，生产环境建议开启）
  # multi_az = true
  
  # 认证模式
  authentication_mode = "rbac"
  
  # 描述
  description = "Terraform 创建的 CCE 集群示例"

  tags = {
    Name        = var.cluster_name
    Environment = "terraform-demo"
    ManagedBy   = "terraform"
  }
}

# 创建节点池
resource "huaweicloud_cce_node_pool" "node_pool" {
  cluster_id = huaweicloud_cce_cluster.cluster.id
  name       = "${var.cluster_name}-node-pool"
  
  # 节点操作系统
  os = "EulerOS 2.9"
  
  # 节点规格
  flavor_id = var.node_flavor
  
  # 初始节点数量
  initial_node_count = var.node_count
  
  # 可用区
  availability_zone = var.availability_zone
  
  # 节点认证相关
  key_pair = huaweicloud_kps_keypair.keypair.name
  
  # 根卷配置
  root_volume {
    size       = 50   # GB
    volumetype = "SSD"  # SSD 磁盘
  }
  
  # 数据卷配置
  data_volumes {
    size       = 100  # GB
    volumetype = "SSD"
  }
  
  # 自动扩缩容（可选）
  # autoscaling {
  #   enable                = true
  #   min_node_count        = 1
  #   max_node_count        = 5
  #   scale_down_cooldown_time = 100
  # }

  tags = {
    Name        = "${var.cluster_name}-node-pool"
    Environment = "terraform-demo"
    ManagedBy   = "terraform"
  }
}

# 创建密钥对（用于 SSH 登录节点）
resource "huaweicloud_kps_keypair" "keypair" {
  name = "${var.cluster_name}-keypair"
  
  # 如果已有公钥，可以导入
  # public_key = file("~/.ssh/id_rsa.pub")
}
