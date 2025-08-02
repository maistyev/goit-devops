resource "kubernetes_namespace" "monitoring" {
  metadata {
    name = var.namespace
  }
}

# Prometheus Helm Release
resource "helm_release" "prometheus" {
  name       = "prometheus"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = var.prometheus_chart_version
  namespace  = kubernetes_namespace.monitoring.metadata[0].name

  values = [
    templatefile("${path.module}/prometheus-values.yaml", {
      storage_class            = var.storage_class
      prometheus_storage_size  = var.prometheus_storage_size
      grafana_admin_password   = var.grafana_admin_password
      retention_days          = var.retention_days
      alertmanager_enabled    = var.alertmanager_enabled
    })
  ]

  depends_on = [kubernetes_namespace.monitoring]
}

# Create ServiceMonitor for Jenkins
resource "kubernetes_manifest" "jenkins_service_monitor" {
  count = var.enable_jenkins_monitoring ? 1 : 0

  manifest = {
    apiVersion = "monitoring.coreos.com/v1"
    kind       = "ServiceMonitor"
    metadata = {
      name      = "jenkins"
      namespace = kubernetes_namespace.monitoring.metadata[0].name
      labels = {
        app = "jenkins"
        release = "prometheus"
      }
    }
    spec = {
      selector = {
        matchLabels = {
          app = "jenkins"
        }
      }
      namespaceSelector = {
        matchNames = ["jenkins"]
      }
      endpoints = [{
        port     = "http"
        interval = "30s"
        path     = "/prometheus"
      }]
    }
  }

  depends_on = [helm_release.prometheus]
}

# Create ServiceMonitor for ArgoCD
resource "kubernetes_manifest" "argocd_service_monitor" {
  count = var.enable_argocd_monitoring ? 1 : 0

  manifest = {
    apiVersion = "monitoring.coreos.com/v1"
    kind       = "ServiceMonitor"
    metadata = {
      name      = "argocd"
      namespace = kubernetes_namespace.monitoring.metadata[0].name
      labels = {
        app = "argocd"
        release = "prometheus"
      }
    }
    spec = {
      selector = {
        matchLabels = {
          app = "argocd"
        }
      }
      namespaceSelector = {
        matchNames = ["argocd"]
      }
      endpoints = [{
        port     = "metrics"
        interval = "30s"
      }]
    }
  }

  depends_on = [helm_release.prometheus]
}

# Create Ingress for Grafana
resource "kubernetes_ingress_v1" "grafana" {
  count = var.enable_grafana_ingress ? 1 : 0

  metadata {
    name      = "grafana"
    namespace = kubernetes_namespace.monitoring.metadata[0].name
    annotations = {
      "kubernetes.io/ingress.class"                = "nginx"
      "nginx.ingress.kubernetes.io/ssl-redirect"   = "true"
      "cert-manager.io/cluster-issuer"             = "letsencrypt-prod"
    }
  }

  spec {
    rule {
      host = var.grafana_host
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = "prometheus-grafana"
              port {
                number = 80
              }
            }
          }
        }
      }
    }

    tls {
      hosts       = [var.grafana_host]
      secret_name = "grafana-tls"
    }
  }

  depends_on = [helm_release.prometheus]
}

# Create custom dashboards ConfigMap
resource "kubernetes_config_map" "grafana_dashboards" {
  metadata {
    name      = "custom-dashboards"
    namespace = kubernetes_namespace.monitoring.metadata[0].name
    labels = {
      grafana_dashboard = "1"
    }
  }

  data = {
    "kubernetes-cluster-dashboard.json" = file("${path.module}/dashboards/kubernetes-cluster.json")
    "django-app-dashboard.json"         = file("${path.module}/dashboards/django-app.json")
  }

  depends_on = [helm_release.prometheus]
}