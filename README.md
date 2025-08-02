# DevOps Infrastructure Deployment Guide

## Попередні вимоги

1. **AWS CLI** налаштований з відповідними правами
2. **Terraform** версії >= 1.0
3. **kubectl** для управління Kubernetes
4. **Git** для роботи з репозиторіями
5. **Domain** для ingress (або використання nip.io для тестування)

## Крок 1: Підготовка змінних

### 1.1 Створити файл `terraform.tfvars`:

```bash
cp terraform.tfvars.example terraform.tfvars
```

### 1.2 Заповнити змінні:

```hcl
# Email для Let's Encrypt
letsencrypt_email = "your-email@example.com"

# Jenkins admin password
jenkins_admin_password = "SecurePassword123!"

# Git credentials
git_username = "your-github-username"
git_token    = "your_github_personal_access_token"

# Git repositories
application_git_repo = "https://github.com/your-org/django-app"
helm_charts_repo     = "your-org/helm-charts"

# Hostnames
argocd_host = "argocd.your-domain.com"
grafana_host = "grafana.your-domain.com"

# Grafana admin password
grafana_admin_password = "AnotherSecurePassword123!"
```

## Крок 2: Ініціалізація та розгортання

### 2.1 Ініціалізація Terraform:

```bash
cd terraform
terraform init
```

### 2.2 Перевірка плану:

```bash
terraform plan
```

### 2.3 Розгортання інфраструктури:

```bash
terraform apply
```

## Крок 3: Налаштування kubectl

Після успішного розгортання, налаштувати kubectl:

```bash
aws eks update-kubeconfig --name lesson-7-eks-cluster --region us-west-2
```

## Крок 4: Перевірка компонентів

### 4.1 Перевірка всіх namespace:

```bash
kubectl get namespaces
```

Має бути:

- `jenkins`
- `argocd`
- `monitoring`
- `ingress-nginx`
- `cert-manager`

### 4.2 Перевірка статусу подів:

```bash
kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring
```

### 4.3 Перевірка Ingress Controller:

```bash
kubectl get svc -n ingress-nginx
```

Записати EXTERNAL-IP Load Balancer'а.

## Крок 5: Доступ до сервісів

### 5.1 Jenkins

#### Через Load Balancer:

```bash
# Отримати URL Jenkins
terraform output jenkins_url
```

#### Через Port-Forward:

```bash
kubectl port-forward svc/jenkins 8080:8080 -n jenkins
```

Відкрити http://localhost:8080

**Логін:** admin  
**Пароль:** `terraform output -raw jenkins_admin_password`

### 5.2 ArgoCD

#### Через Ingress:

Якщо налаштований домен, відкрийте https://argocd.your-domain.com

#### Через Port-Forward:

```bash
kubectl port-forward svc/argocd-server 8081:443 -n argocd
```

Відкрити https://localhost:8081

**Логін:** admin  
**Пароль:** `terraform output -raw argocd_initial_admin_password`

### 5.3 Grafana

#### Через Ingress:

Якщо налаштований домен, відкрити https://grafana.your-domain.com

#### Через Port-Forward:

```bash
kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring
```

Відкрийте http://localhost:3000

**Логін:** admin  
**Пароль:** `terraform output -raw grafana_admin_password`

### 5.4 Prometheus

```bash
kubectl port-forward svc/prometheus-kube-prometheus-prometheus 9090:9090 -n monitoring
```

Відкрийте http://localhost:9090

## Крок 6: Налаштування CI/CD Pipeline

### 6.1 Налаштування Jenkins Pipeline

1. Увійти в Jenkins
2. Створити новий Pipeline job
3. Налаштувати його на використання Jenkinsfile з репозиторію

### 6.2 Налаштування ArgoCD Application

1. Увійти в ArgoCD
2. Перевірити наявність застосунку `django-app`
3. Синхронізувати його для першого розгортання

## Крок 7: Перевірка моніторингу

### 7.1 В Grafana:

1. Перейти до Dashboards
2. Знайти:
   - Kubernetes Cluster Overview
   - Django Application Dashboard
   - Node Exporter Full
   - NGINX Ingress Controller

### 7.2 Перевірка метрик:

1. CPU та Memory використання по подах
2. Request rate через Ingress
3. Стан кластера та нод

## Крок 8: Тестування CI/CD

### 8.1 Зробити зміни в коді:

```bash
git clone https://github.com/your-org/django-app
cd django-app
# Зробити зміни
git add .
git commit -m "Test CI/CD"
git push
```

### 8.2 Спостерігати за процесом:

1. Jenkins автоматично запустить збірку
2. Після успішної збірки, новий образ буде завантажено в ECR
3. ArgoCD виявить зміни та розгорне нову версію

## Крок 9: Налаштування доменів (опціонально)

Якщо є домен:

1. Створити A записи для:

   - `argocd.your-domain.com` → NGINX Load Balancer IP
   - `grafana.your-domain.com` → NGINX Load Balancer IP

2. Дочекатися поширення DNS (5-10 хвилин)

3. Перевірити HTTPS сертифікати (Let's Encrypt повинен автоматично їх видати)

## Крок 10: Перевірка бази даних

### 10.1 Отримати дані підключення:

```bash
echo "Endpoint: $(terraform output -raw rds_endpoint)"
echo "Database: $(terraform output -raw rds_database_name)"
echo "Username: $(terraform output -raw rds_master_username)"
echo "Password: $(terraform output -raw rds_master_password)"
```

### 10.2 Перевірити підключення з поду:

```bash
kubectl run psql-test --image=postgres:16 -it --rm -- psql \
  "postgresql://$(terraform output -raw rds_master_username):$(terraform output -raw rds_master_password)@$(terraform output -raw rds_endpoint)/$(terraform output -raw rds_database_name)"
```
