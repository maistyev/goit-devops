output "jenkins_url" {
  description = "URL to access Jenkins"
  value       = "http://${data.kubernetes_service.jenkins.status[0].load_balancer[0].ingress[0].hostname}:8080"
  depends_on  = [helm_release.jenkins]
}

output "jenkins_admin_password" {
  description = "Admin password for Jenkins"
  value       = var.jenkins_admin_password
  sensitive   = true
}

output "jenkins_namespace" {
  description = "Kubernetes namespace where Jenkins is installed"
  value       = kubernetes_namespace.jenkins.metadata[0].name
}

output "jenkins_service_account_role_arn" {
  description = "ARN of the IAM role for Jenkins service account"
  value       = aws_iam_role.jenkins_role.arn
}

data "kubernetes_service" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
  
  depends_on = [helm_release.jenkins]
}