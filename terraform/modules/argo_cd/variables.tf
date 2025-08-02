variable "namespace" {
  description = "Kubernetes namespace for Argo CD"
  type        = string
  default     = "argocd"
}

variable "argocd_chart_version" {
  description = "Version of Argo CD Helm chart"
  type        = string
  default     = "6.0.0"
}

variable "server_service_type" {
  description = "Service type for Argo CD server"
  type        = string
  default     = "ClusterIP"
}

variable "admin_enabled" {
  description = "Enable admin user"
  type        = bool
  default     = true
}

variable "dex_enabled" {
  description = "Enable Dex for SSO"
  type        = bool
  default     = false
}

variable "ha_enabled" {
  description = "Enable high availability"
  type        = bool
  default     = false
}

variable "argocd_host" {
  description = "Hostname for Argo CD ingress"
  type        = string
  default     = "argocd.yourdomain.com"
}

variable "applications_namespace" {
  description = "Default namespace for applications"
  type        = string
  default     = "default"
}

variable "helm_repo_url" {
  description = "URL of the Git repository containing Helm charts"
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