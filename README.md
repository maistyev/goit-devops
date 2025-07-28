# Lesson 7 - Kubernetes Deployment with Terraform and Helm

## 📋 Опис проєкту

Цей проєкт розгортає Django-застосунок з lesson-4 на AWS Kubernetes (EKS) за допомогою Terraform та Helm.

### Що створюється:

- **AWS Infrastructure**: VPC, Subnets, NAT Gateways, Internet Gateway
- **EKS Cluster**: Kubernetes кластер з автомасштабуванням
- **ECR**: Docker registry для зберігання образів
- **Helm Deployment**: Django застосунок з HPA та Ingress

## 🏗️ Структура проєкту lesson-7

```
lesson-7/
│
├── terraform/                    # Terraform інфраструктура
│   ├── main.tf
│   ├── backend.tf
│   ├── outputs.tf
│   └── modules/
│       ├── s3-backend/
│       ├── vpc/
│       ├── ecr/
│       └── eks/
│
├── charts/                     # Helm charts
│   └── django-app/
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
│
├── deploy.sh                   # Скрипт автоматичного розгортання
├── DEPLOYMENT_GUIDE.md         # Детальна інструкція
└── README.md                   # Ця документація
```

**Важливо**: Django залишається в гілці lesson-4. В lesson-7 тільки конфігурація.

## 🚀 Швидкий старт

### Ручне розгортання

#### 1. Створення інфраструктури

```bash
cd terraform
terraform init
terraform apply
```

#### 2. Налаштування kubectl

```bash
aws eks update-kubeconfig --name lesson-7-eks-cluster --region us-west-2
```

#### 3. Збірка та завантаження Docker образу

```bash
# Отримати URL ECR з Terraform
ECR_URL=$(terraform output -raw ecr_repository_url)

# Login до ECR
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin $ECR_URL

# Перейти до вашого Django проекту з lesson-4
cd ../../lesson-4/django_app

# Збірка образу
docker build -t django-app:latest .

# Тегування та push
docker tag django-app:latest $ECR_URL:latest
docker push $ECR_URL:latest
```

#### 4. Встановлення NGINX Ingress Controller

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.0/deploy/static/provider/aws/deploy.yaml
```

#### 5. Встановлення cert-manager

```bash
# Встановлення cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.14.4/cert-manager.yaml

# Створення ClusterIssuer
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF
```

#### 6. Розгортання Django через Helm

```bash
cd ../charts/django-app

# Створити файл з налаштуваннями
cat > custom-values.yaml <<EOF
image:
  repository: $ECR_URL
  tag: latest

ingress:
  enabled: true
  className: nginx
  host: yourdomain.com
  tls: true

django:
  secret_key: "your-secret-key"
  allowed_hosts: "yourdomain.com"
EOF

# Встановити Helm chart
helm install django-app . -f custom-values.yaml
```

## 🔧 Конфігурація

### Terraform Variables

| Variable              | Description               | Default                |
| --------------------- | ------------------------- | ---------------------- |
| `cluster_name`        | Назва EKS кластера        | `lesson-7-eks-cluster` |
| `node_instance_types` | Типи EC2 інстансів        | `["t3.medium"]`        |
| `node_desired_size`   | Бажана кількість нод      | `2`                    |
| `node_min_size`       | Мінімальна кількість нод  | `2`                    |
| `node_max_size`       | Максимальна кількість нод | `6`                    |

### Helm Values

Основні параметри в `values.yaml`:

```yaml
# Image configuration
image:
  repository: "" # ECR repository URL
  tag: "latest"

# Service configuration
service:
  type: LoadBalancer
  port: 80

# Ingress configuration
ingress:
  enabled: true
  className: nginx
  host: yourdomain.com
  tls: true

# Autoscaling
autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 6
  targetCPUUtilizationPercentage: 70

# Django configuration
django:
  settings_module: "myproject.settings"
  allowed_hosts: "*"
  debug: "False"
```

## 🔍 Перевірка розгортання

### Перевірити стан подів

```bash
kubectl get pods -l app.kubernetes.io/name=django-app
```

### Перевірити HPA

```bash
kubectl get hpa
```

### Перевірити Ingress

```bash
kubectl get ingress
```

### Отримати URL Load Balancer

```bash
# Для Service типу LoadBalancer
kubectl get svc django-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Для Ingress
kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

## 🧪 Тестування автомасштабування

```bash
# Створити навантаження
kubectl run -i --tty load-generator --rm --image=busybox --restart=Never -- /bin/sh -c "while sleep 0.01; do wget -q -O- http://django-app/health/; done"

# Спостерігати за HPA
kubectl get hpa django-app --watch
```

## 🧹 Видалення ресурсів

```bash
# Видалити Helm release
helm uninstall django-app

# Видалити інфраструктуру
cd terraform
terraform destroy
```
