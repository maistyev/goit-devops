variable "namespace" {
  description = "Kubernetes namespace for Jenkins"
  type        = string
  default     = "jenkins"
}

variable "jenkins_chart_version" {
  description = "Version of Jenkins Helm chart"
  type        = string
  default     = "5.0.0"
}

variable "jenkins_admin_password" {
  description = "Admin password for Jenkins"
  type        = string
  sensitive   = true
}

variable "jenkins_service_type" {
  description = "Service type for Jenkins"
  type        = string
  default     = "LoadBalancer"
}

variable "jenkins_storage_size" {
  description = "Storage size for Jenkins PVC"
  type        = string
  default     = "10Gi"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN of the OIDC provider for the EKS cluster"
  type        = string
}

variable "oidc_provider_url" {
  description = "URL of the OIDC provider for the EKS cluster"
  type        = string
}

variable "ecr_repository_url" {
  description = "URL of the ECR repository"
  type        = string
}

variable "git_username" {
  description = "Git username for repository access"
  type        = string
}

variable "git_token" {
  description = "Git token for repository access"
  type        = string
  sensitive   = true
}

variable "git_credentials_id" {
  description = "ID for Git credentials in Jenkins"
  type        = string
  default     = "git-credentials"
}

variable "application_git_repo" {
  description = "Git repository URL for the application"
  type        = string
}

variable "helm_charts_repo" {
  description = "Git repository URL for Helm charts"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}