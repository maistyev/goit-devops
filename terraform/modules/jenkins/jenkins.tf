resource "kubernetes_namespace" "jenkins" {
  metadata {
    name = var.namespace
  }
}

resource "kubernetes_service_account" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
    annotations = {
      "eks.amazonaws.com/role-arn" = aws_iam_role.jenkins_role.arn
    }
  }
}

# IAM Role for Jenkins
resource "aws_iam_role" "jenkins_role" {
  name = "${var.cluster_name}-jenkins-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRoleWithWebIdentity"
      Effect = "Allow"
      Principal = {
        Federated = var.oidc_provider_arn
      }
      Condition = {
        StringEquals = {
          "${replace(var.oidc_provider_url, "https://", "")}:sub" = "system:serviceaccount:${var.namespace}:jenkins"
          "${replace(var.oidc_provider_url, "https://", "")}:aud" = "sts.amazonaws.com"
        }
      }
    }]
  })
}

# ECR Policy for Jenkins
resource "aws_iam_policy" "jenkins_ecr_policy" {
  name        = "${var.cluster_name}-jenkins-ecr-policy"
  description = "Policy for Jenkins to push images to ECR"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeRepositories",
          "ecr:ListImages"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "jenkins_ecr_policy" {
  policy_arn = aws_iam_policy.jenkins_ecr_policy.arn
  role       = aws_iam_role.jenkins_role.name
}

# Persistent Volume for Jenkins
resource "kubernetes_persistent_volume_claim" "jenkins_pvc" {
  metadata {
    name      = "jenkins-pvc"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  spec {
    access_modes = ["ReadWriteOnce"]
    storage_class_name = "gp2"
    
    resources {
      requests = {
        storage = var.jenkins_storage_size
      }
    }
  }
}

# Helm Release for Jenkins
resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.jenkins_chart_version
  namespace  = kubernetes_namespace.jenkins.metadata[0].name

  values = [
    templatefile("${path.module}/values.yaml", {
      admin_password     = var.jenkins_admin_password
      service_type       = var.jenkins_service_type
      storage_class      = "gp2"
      storage_size       = var.jenkins_storage_size
      service_account    = kubernetes_service_account.jenkins.metadata[0].name
      ecr_repository_url = var.ecr_repository_url
      git_credentials_id = var.git_credentials_id
      aws_region         = var.aws_region
    })
  ]

  depends_on = [
    kubernetes_namespace.jenkins,
    kubernetes_service_account.jenkins,
    kubernetes_persistent_volume_claim.jenkins_pvc
  ]
}

# Create Git credentials secret
resource "kubernetes_secret" "git_credentials" {
  metadata {
    name      = "git-credentials"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  data = {
    username = var.git_username
    password = var.git_token
  }

  type = "Opaque"
}

# Create Jenkins jobs ConfigMap
resource "kubernetes_config_map" "jenkins_jobs" {
  metadata {
    name      = "jenkins-jobs"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  data = {
    "django-pipeline.xml" = templatefile("${path.module}/jenkins-pipeline.xml", {
      git_repo_url       = var.application_git_repo
      git_credentials_id = var.git_credentials_id
      ecr_repository_url = var.ecr_repository_url
      helm_repo_url      = var.helm_charts_repo
      aws_region         = var.aws_region
    })
  }
}