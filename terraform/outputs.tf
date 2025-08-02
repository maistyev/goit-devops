# S3 Backend outputs
output "s3_bucket_name" {
  description = "Name of the S3 bucket for Terraform state"
  value       = module.s3_backend.bucket_name
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table for state locking"
  value       = module.s3_backend.table_name
}

# VPC outputs
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnet_ids
}

# ECR outputs
output "ecr_repository_url" {
  description = "URL of the ECR repository"
  value       = module.ecr.repository_url
}

# EKS outputs
output "eks_cluster_id" {
  description = "The name/id of the EKS cluster"
  value       = module.eks.cluster_id
}

output "eks_cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "eks_node_group_id" {
  description = "ID of the EKS Node Group"
  value       = module.eks.node_group_id
}

output "eks_oidc_provider_arn" {
  description = "ARN of the OIDC Provider for IRSA"
  value       = module.eks.oidc_provider_arn
}

# Kubeconfig command
output "update_kubeconfig_command" {
  description = "Command to update kubeconfig"
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_id} --region us-west-2"
}

# NGINX Ingress outputs
output "nginx_ingress_controller_url" {
  description = "URL of the NGINX Ingress Controller"
  value       = data.kubernetes_service.nginx_ingress.status[0].load_balancer[0].ingress[0].hostname
  depends_on  = [helm_release.nginx_ingress]
}

# Jenkins outputs
output "jenkins_url" {
  description = "URL to access Jenkins"
  value       = module.jenkins.jenkins_url
}

output "jenkins_admin_password" {
  description = "Admin password for Jenkins"
  value       = module.jenkins.jenkins_admin_password
  sensitive   = true
}

# Argo CD outputs
output "argocd_server_url" {
  description = "URL to access Argo CD server"
  value       = module.argo_cd.argocd_server_url
}

output "argocd_initial_admin_password" {
  description = "Initial admin password for Argo CD"
  value       = module.argo_cd.argocd_initial_admin_password
  sensitive   = true
}

# Get NGINX Ingress service
data "kubernetes_service" "nginx_ingress" {
  metadata {
    name      = "ingress-nginx-controller"
    namespace = "ingress-nginx"
  }
  
  depends_on = [helm_release.nginx_ingress]
}

# RDS outputs
output "rds_endpoint" {
  description = "RDS instance endpoint"
  value       = module.rds.endpoint
}

output "rds_port" {
  description = "RDS instance port"
  value       = module.rds.port
}

output "rds_database_name" {
  description = "Name of the database"
  value       = module.rds.database_name
}

output "rds_master_username" {
  description = "Master username for the database"
  value       = module.rds.master_username
}

output "rds_master_password" {
  description = "Master password for the database"
  value       = module.rds.master_password
  sensitive   = true
}

output "rds_security_group_id" {
  description = "Security group ID of the RDS instance"
  value       = module.rds.security_group_id
}

# Monitoring outputs
output "grafana_url" {
  description = "URL to access Grafana"
  value       = module.monitoring.grafana_url
}

output "grafana_admin_password" {
  description = "Admin password for Grafana"
  value       = module.monitoring.grafana_admin_password
  sensitive   = true
}

output "prometheus_url" {
  description = "URL to access Prometheus"
  value       = module.monitoring.prometheus_url
}

output "monitoring_namespace" {
  description = "Kubernetes namespace where monitoring stack is installed"
  value       = module.monitoring.namespace
}