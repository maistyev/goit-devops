output "prometheus_url" {
  description = "URL to access Prometheus"
  value       = "http://prometheus-kube-prometheus-prometheus.${var.namespace}.svc.cluster.local:9090"
}

output "grafana_url" {
  description = "URL to access Grafana"
  value       = var.enable_grafana_ingress ? "https://${var.grafana_host}" : "Use port-forward: kubectl port-forward svc/prometheus-grafana 3000:80 -n ${var.namespace}"
}

output "grafana_admin_username" {
  description = "Admin username for Grafana"
  value       = "admin"
}

output "grafana_admin_password" {
  description = "Admin password for Grafana"
  value       = var.grafana_admin_password
  sensitive   = true
}

output "alertmanager_url" {
  description = "URL to access Alertmanager"
  value       = var.alertmanager_enabled ? "http://prometheus-kube-prometheus-alertmanager.${var.namespace}.svc.cluster.local:9093" : "Alertmanager is disabled"
}

output "namespace" {
  description = "Kubernetes namespace where monitoring stack is installed"
  value       = kubernetes_namespace.monitoring.metadata[0].name
}