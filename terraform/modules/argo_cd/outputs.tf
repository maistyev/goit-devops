output "argocd_server_url" {
  description = "URL to access Argo CD server"
  value       = "https://${var.argocd_host}"
}

output "argocd_initial_admin_password" {
  description = "Initial admin password for Argo CD"
  value       = data.kubernetes_secret.argocd_initial_admin_secret.data["password"]
  sensitive   = true
}

output "argocd_namespace" {
  description = "Kubernetes namespace where Argo CD is installed"
  value       = kubernetes_namespace.argocd.metadata[0].name
}

output "argocd_server_service_name" {
  description = "Name of the Argo CD server service"
  value       = "argocd-server"
}