terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
  }
}

provider "aws" {
  region = "us-west-2"
}

# Configure Kubernetes provider
data "aws_eks_cluster" "cluster" {
  name = module.eks.cluster_id
}

data "aws_eks_cluster_auth" "cluster" {
  name = module.eks.cluster_id
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.cluster.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.cluster.token
}

provider "helm" {
  kubernetes {
    host                   = data.aws_eks_cluster.cluster.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.cluster.token
  }
}

# S3 Backend module
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "goit-devops-hw-s3-bucket"
  table_name  = "terraform-locks"
}

# VPC module
module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["us-west-2a", "us-west-2b", "us-west-2c"]
  vpc_name           = "lesson-7-vpc"
}

# ECR module
module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "lesson-7-ecr"
  scan_on_push = true
}

# EKS module
module "eks" {
  source               = "./modules/eks"
  cluster_name         = "lesson-7-eks-cluster"
  vpc_id               = module.vpc.vpc_id
  public_subnet_ids    = module.vpc.public_subnet_ids
  private_subnet_ids   = module.vpc.private_subnet_ids
  node_instance_types  = ["t3.medium"]
  node_desired_size    = 2
  node_max_size        = 4
  node_min_size        = 2
}

# Install NGINX Ingress Controller
resource "helm_release" "nginx_ingress" {
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  namespace  = "ingress-nginx"
  
  create_namespace = true
  
  set {
    name  = "controller.service.type"
    value = "LoadBalancer"
  }
  
  depends_on = [module.eks]
}

# Install cert-manager
resource "helm_release" "cert_manager" {
  name       = "cert-manager"
  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  namespace  = "cert-manager"
  version    = "v1.14.4"
  
  create_namespace = true
  
  set {
    name  = "installCRDs"
    value = "true"
  }
  
  depends_on = [module.eks]
}

# Create ClusterIssuer for Let's Encrypt
resource "kubernetes_manifest" "letsencrypt_issuer" {
  manifest = {
    apiVersion = "cert-manager.io/v1"
    kind       = "ClusterIssuer"
    metadata = {
      name = "letsencrypt-prod"
    }
    spec = {
      acme = {
        server = "https://acme-v02.api.letsencrypt.org/directory"
        email  = var.letsencrypt_email
        privateKeySecretRef = {
          name = "letsencrypt-prod"
        }
        solvers = [{
          http01 = {
            ingress = {
              class = "nginx"
            }
          }
        }]
      }
    }
  }
  
  depends_on = [helm_release.cert_manager]
}

# Jenkins module
module "jenkins" {
  source = "./modules/jenkins"
  
  namespace              = "jenkins"
  cluster_name           = module.eks.cluster_id
  oidc_provider_arn      = module.eks.oidc_provider_arn
  oidc_provider_url      = data.aws_eks_cluster.cluster.identity[0].oidc[0].issuer
  ecr_repository_url     = module.ecr.repository_url
  jenkins_admin_password = var.jenkins_admin_password
  git_username           = var.git_username
  git_token              = var.git_token
  application_git_repo   = var.application_git_repo
  helm_charts_repo       = var.helm_charts_repo
  
  depends_on = [
    module.eks,
    helm_release.nginx_ingress
  ]
}

# Argo CD module
module "argo_cd" {
  source = "./modules/argo_cd"
  
  namespace      = "argocd"
  helm_repo_url  = "https://github.com/${var.helm_charts_repo}"
  git_username   = var.git_username
  git_token      = var.git_token
  argocd_host    = var.argocd_host
  
  depends_on = [
    module.eks,
    helm_release.nginx_ingress,
    helm_release.cert_manager,
    kubernetes_manifest.letsencrypt_issuer
  ]
}

# RDS Module
module "rds" {
  source = "./modules/rds"

  # Basic configuration
  identifier     = "django-app-db"
  use_aurora     = false  # Set to true for Aurora
  engine         = "postgres"
  engine_version = "16.1"
  instance_class = "db.t3.micro"

  # Database configuration
  database_name   = "django_db"
  master_username = "django_user"
  # Password will be auto-generated if not specified

  # Network configuration
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids
  
  # Allow access from EKS nodes
  allowed_security_group_ids = [module.eks.node_security_group_id]

  # Storage
  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp3"
  storage_encrypted     = true

  # High availability
  multi_az = false  # Set to true for production

  # Backup
  backup_retention_period = 7
  skip_final_snapshot    = true  # Set to false for production

  # Parameters
  parameters = {
    max_connections = "100"
    log_statement   = "all"
    work_mem        = "4096"
  }

  tags = {
    Environment = "lesson-9"
    Application = "django-app"
  }
}

# Monitoring Module (Prometheus + Grafana)
module "monitoring" {
  source = "./modules/monitoring"
  
  namespace               = "monitoring"
  grafana_admin_password  = var.grafana_admin_password
  grafana_host           = var.grafana_host
  enable_jenkins_monitoring = true
  enable_argocd_monitoring  = true
  
  depends_on = [
    module.eks,
    helm_release.nginx_ingress,
    helm_release.cert_manager,
    helm_release.aws_ebs_csi_driver,
    module.jenkins,
    module.argo_cd
  ]
}