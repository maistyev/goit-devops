resource "kubernetes_namespace" "argocd" {
  metadata {
    name = var.namespace
  }
}

# Helm Release for Argo CD
resource "helm_release" "argocd" {
  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.argocd_chart_version
  namespace  = kubernetes_namespace.argocd.metadata[0].name

  values = [
    templatefile("${path.module}/values.yaml", {
      server_service_type = var.server_service_type
      admin_enabled       = var.admin_enabled
      dex_enabled         = var.dex_enabled
      ha_enabled          = var.ha_enabled
    })
  ]

  depends_on = [kubernetes_namespace.argocd]
}

# Deploy Argo CD applications
resource "helm_release" "argocd_apps" {
  name      = "argocd-apps"
  chart     = "${path.module}/charts"
  namespace = kubernetes_namespace.argocd.metadata[0].name

  values = [
    yamlencode({
      applications = [
        {
          name            = "django-app"
          namespace       = var.applications_namespace
          project         = "default"
          source = {
            repoURL        = var.helm_repo_url
            path           = "charts/django-app"
            targetRevision = "HEAD"
            helm = {
              valueFiles = ["values.yaml"]
            }
          }
          destination = {
            server = "https://kubernetes.default.svc"
          }
          syncPolicy = {
            automated = {
              prune     = true
              selfHeal  = true
              allowEmpty = false
            }
            syncOptions = [
              "CreateNamespace=true"
            ]
          }
        }
      ]
      
      repositories = [
        {
          name = "helm-charts"
          url  = var.helm_repo_url
          type = "git"
          credential = {
            username = var.git_username
            password = var.git_token
          }
        }
      ]
    })
  ]

  depends_on = [helm_release.argocd]
}

# Create RBAC for Argo CD to manage resources
resource "kubernetes_cluster_role" "argocd_application_controller" {
  metadata {
    name = "argocd-application-controller"
  }

  rule {
    api_groups = ["*"]
    resources  = ["*"]
    verbs      = ["*"]
  }
}

resource "kubernetes_cluster_role_binding" "argocd_application_controller" {
  metadata {
    name = "argocd-application-controller"
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "ClusterRole"
    name      = kubernetes_cluster_role.argocd_application_controller.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = "argocd-application-controller"
    namespace = kubernetes_namespace.argocd.metadata[0].name
  }
}

# Get initial admin password
data "kubernetes_secret" "argocd_initial_admin_secret" {
  metadata {
    name      = "argocd-initial-admin-secret"
    namespace = kubernetes_namespace.argocd.metadata[0].name
  }

  depends_on = [helm_release.argocd]
}

# Create ingress for Argo CD
resource "kubernetes_ingress_v1" "argocd_server" {
  metadata {
    name      = "argocd-server-ingress"
    namespace = kubernetes_namespace.argocd.metadata[0].name
    annotations = {
      "kubernetes.io/ingress.class"                    = "nginx"
      "nginx.ingress.kubernetes.io/ssl-redirect"       = "true"
      "nginx.ingress.kubernetes.io/backend-protocol"   = "HTTPS"
      "cert-manager.io/cluster-issuer"                 = "letsencrypt-prod"
    }
  }

  spec {
    rule {
      host = var.argocd_host
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = "argocd-server"
              port {
                number = 443
              }
            }
          }
        }
      }
    }

    tls {
      hosts       = [var.argocd_host]
      secret_name = "argocd-server-tls"
    }
  }

  depends_on = [helm_release.argocd]
}