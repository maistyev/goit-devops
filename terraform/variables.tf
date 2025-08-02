# Email for Let's Encrypt
variable "letsencrypt_email" {
  description = "Email for Let's Encrypt certificate"
  type        = string
}

# Jenkins variables
variable "jenkins_admin_password" {
  description = "Admin password for Jenkins"
  type        = string
  sensitive   = true
}

# Git credentials
variable "git_username" {
  description = "Git username for repository access"
  type        = string
}

variable "git_token" {
  description = "Git token for repository access"
  type        = string
  sensitive   = true
}

# Git repositories
variable "application_git_repo" {
  description = "Git repository URL for the application"
  type        = string
  default     = "https://github.com/your-org/django-app"
}

variable "helm_charts_repo" {
  description = "Git repository path for Helm charts (without https://github.com/)"
  type        = string
  default     = "your-org/helm-charts"
}

# Argo CD host
variable "argocd_host" {
  description = "Hostname for Argo CD ingress"
  type        = string
  default     = "argocd.yourdomain.com"
}

# Grafana variables
variable "grafana_admin_password" {
  description = "Admin password for Grafana"
  type        = string
  sensitive   = true
}

variable "grafana_host" {
  description = "Hostname for Grafana ingress"
  type        = string
  default     = "grafana.yourdomain.com"
}