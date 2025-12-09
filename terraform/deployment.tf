# Kubernetes Deployment 配置

# 配置 Kubernetes Provider（使用 CCE 集群的 kubeconfig）
provider "kubernetes" {
  host                   = huaweicloud_cce_cluster.cluster.certificate_cluster.0.server
  cluster_ca_certificate = base64decode(huaweicloud_cce_cluster.cluster.certificate_cluster.0.certificate_authority_data)
  
  # 使用华为云客户端证书认证
  client_certificate     = base64decode(huaweicloud_cce_cluster.cluster.certificate_user.0.client_certificate_data)
  client_key             = base64decode(huaweicloud_cce_cluster.cluster.certificate_user.0.client_key_data)
}

# 创建 Namespace（可选）
resource "kubernetes_namespace" "demo" {
  metadata {
    name = "terraform-demo"
    
    labels = {
      name        = "terraform-demo"
      environment = "demo"
      managed-by  = "terraform"
    }
  }
  
  depends_on = [
    huaweicloud_cce_node_pool.node_pool
  ]
}

# 创建 Deployment
resource "kubernetes_deployment" "nginx" {
  metadata {
    name      = var.deployment_name
    namespace = kubernetes_namespace.demo.metadata[0].name
    
    labels = {
      app         = "nginx"
      environment = "demo"
      managed-by  = "terraform"
    }
  }

  spec {
    replicas = var.deployment_replicas

    selector {
      match_labels = {
        app = "nginx"
      }
    }

    template {
      metadata {
        labels = {
          app         = "nginx"
          environment = "demo"
        }
      }

      spec {
        container {
          name  = "nginx"
          image = "nginx:1.25-alpine"

          port {
            container_port = 80
            name           = "http"
            protocol       = "TCP"
          }

          # 资源限制
          resources {
            limits = {
              cpu    = "500m"
              memory = "512Mi"
            }
            requests = {
              cpu    = "250m"
              memory = "256Mi"
            }
          }

          # 健康检查
          liveness_probe {
            http_get {
              path = "/"
              port = 80
            }
            initial_delay_seconds = 10
            period_seconds        = 10
            timeout_seconds       = 5
            failure_threshold     = 3
          }

          readiness_probe {
            http_get {
              path = "/"
              port = 80
            }
            initial_delay_seconds = 5
            period_seconds        = 5
            timeout_seconds       = 3
            failure_threshold     = 3
          }
        }
      }
    }
  }
  
  # 确保节点池创建完成后再创建 Deployment
  depends_on = [
    huaweicloud_cce_node_pool.node_pool
  ]
}

# 创建 Service（暴露 Deployment）
resource "kubernetes_service" "nginx" {
  metadata {
    name      = "${var.deployment_name}-service"
    namespace = kubernetes_namespace.demo.metadata[0].name
    
    labels = {
      app = "nginx"
    }
  }

  spec {
    selector = {
      app = kubernetes_deployment.nginx.metadata[0].labels.app
    }

    port {
      port        = 80
      target_port = 80
      protocol    = "TCP"
      name        = "http"
    }

    type = "LoadBalancer"  # 创建华为云 ELB 负载均衡器
  }
  
  depends_on = [
    kubernetes_deployment.nginx
  ]
}
