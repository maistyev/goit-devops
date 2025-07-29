# Lesson 9 - Kubernetes CI/CD with Jenkins and Argo CD

## 📋 Опис проєкту

Цей проєкт реалізує повний CI/CD pipeline для Django-застосунку на AWS EKS з використанням:

- **Terraform** - для створення інфраструктури (EKS, VPC, ECR)
- **Jenkins** - для CI (збірка та публікація Docker образів)
- **Argo CD** - для CD (автоматичне розгортання в Kubernetes)
- **Helm** - для пакування та управління застосунками

## 🏗️ Архітектура CI/CD

```
Developer → GitHub → Jenkins → ECR → Argo CD → EKS Cluster
```

1. **Developer** пушить код в GitHub
2. **Jenkins** автоматично збирає Docker образ
3. **ECR** зберігає Docker образи
4. **Jenkins** оновлює Helm chart з новою версією
5. **Argo CD** синхронізує зміни в EKS кластер

## 🚀 Як застосувати Terraform

### 1. Підготовка

```bash
# Клонувати репозиторій
git clone <repo-url>
cd lesson-9/terraform

# Створити файл зі змінними
cp terraform.tfvars.example terraform.tfvars

# Відредагувати terraform.tfvars
nano terraform.tfvars
```

### 2. Розгортання інфраструктури

```bash
# Ініціалізація Terraform
terraform init

# Перевірка що буде створено
terraform plan

# Створення інфраструктури (займе ~15-20 хвилин)
terraform apply

```

### 3. Збереження важливих даних

```bash
# Збереження outputs для подальшого використання
terraform output > terraform-outputs.txt

# Налаштування kubectl
aws eks update-kubeconfig --name $(terraform output -raw eks_cluster_id) --region us-west-2

# Перевірка підключення
kubectl get nodes
```

## 🔧 Як перевірити Jenkins Job

### 1. Доступ до Jenkins

```bash
# Отримати URL Jenkins
JENKINS_URL=$(kubectl get svc -n jenkins jenkins -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Jenkins доступний за адресою: http://$JENKINS_URL:8080"

# Отримати пароль адміністратора
echo "Jenkins admin password: $(terraform output -raw jenkins_admin_password)"
```

### 2. Створення Pipeline Job

1. Відкрити Jenkins в браузері: `http://<JENKINS_URL>:8080`
2. Увійти:
   - Username: `admin`
   - Password: (з попереднього кроку)
3. Створити новий Job:
   - Click **"New Item"**
   - Name: `django-app-pipeline`
   - Type: **"Pipeline"**
   - Click **"OK"**

### 3. Налаштування Pipeline

У налаштуваннях Job:

1. Pipeline section:
   - Definition: **"Pipeline script from SCM"**
   - SCM: **"Git"**
   - Repository URL: `https://github.com/your-org/django-app`
   - Credentials: **"Add"** → додайте ваші GitHub credentials
   - Branch: `*/main`
   - Script Path: `Jenkinsfile`
2. Click **"Save"**

### 4. Запуск та моніторинг Job

```bash
# Запустіть Job вручну (перший раз)
# В Jenkins UI: Click "Build Now"

# Або через CLI
curl -X POST http://$JENKINS_URL:8080/job/django-app-pipeline/build \
  --user admin:$(terraform output -raw jenkins_admin_password)

# Перегляд логів через kubectl
kubectl logs -n jenkins -l app.kubernetes.io/name=jenkins -f

# Перегляд логів конкретної збірки
kubectl logs -n jenkins -l jenkins/label=jenkins-agent
```

### 5. Перевірка результатів збірки

В Jenkins UI:

- ✅ **Blue ocean view**: візуалізація pipeline
- ✅ **Console output**: детальні логи кожного кроку
- ✅ **Build history**: історія всіх збірок

Успішна збірка повинна показати:

```
[SUCCESS] Docker image built
[SUCCESS] Image pushed to ECR
[SUCCESS] Helm chart updated
[SUCCESS] Changes pushed to Git
```

## 🎯 Як побачити результат в Argo CD

### 1. Доступ до Argo CD

```bash
# Отримати початковий пароль admin
ARGOCD_PASSWORD=$(kubectl get secret -n argocd argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
echo "Argo CD admin password: $ARGOCD_PASSWORD"

# Отримати URL для доступу
NGINX_URL=$(kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Налаштуйте DNS для argocd.yourdomain.com щоб вказував на: $NGINX_URL"
```

### 2. Вхід в Argo CD UI

1. Відкрити в браузері: `https://argocd.yourdomain.com`
2. Увійти:
   - Username: `admin`
   - Password: (з попереднього кроку)

### 3. Перегляд Application

В Argo CD UI можна побачити:

- **Application**: `django-app`
- **Sync Status**: `Synced` (зелений) або `OutOfSync` (жовтий)
- **Health Status**: `Healthy` (зелений) або `Progressing` (синій)

### 4. Моніторинг синхронізації

```bash
# Через CLI - список всіх applications
kubectl get applications -n argocd

# Детальна інформація про application
kubectl describe application django-app -n argocd

# Статус синхронізації
kubectl get application django-app -n argocd -o jsonpath='{.status.sync.status}'

# Перегляд подій
kubectl get events -n argocd --sort-by='.lastTimestamp'
```

## 📊 Повний CI/CD Flow

### 1. Тригер Pipeline

```bash
# Зробити зміну в коді
cd /path/to/your/django-app
echo "# Test CI/CD" >> README.md
git add README.md
git commit -m "Test CI/CD pipeline"
git push origin main
```

### 2. Спостереження за процесом

**В Jenkins:**

- Новий build автоматично запуститься
- Переглядайте прогрес в real-time

**В ECR:**

```bash
# Перевірки нового образу
aws ecr describe-images --repository-name lesson-7-ecr --region us-west-2 \
  --query 'sort_by(imageDetails,& imagePushedAt)[-1]'
```

**В Argo CD:**

- Application змінить статус на "OutOfSync"
- Через декілька секунд почнеться синхронізація
- Нові поди будуть розгорнуті

**В Kubernetes:**

```bash
# Спостереження за оновленням подів
kubectl get pods -l app.kubernetes.io/name=django-app -w

# Перевірка нової версії
kubectl describe deployment django-app | grep Image
```

## 🔍 Команди для перевірки

### Швидка перевірка всього стеку

```bash
# Jenkins статус
kubectl get all -n jenkins

# Argo CD статус
kubectl get all -n argocd

# Django app статус
kubectl get all -l app.kubernetes.io/name=django-app

# Перевірка HPA
kubectl get hpa

# Всі ingress
kubectl get ingress -A
```

### Діагностика проблем

```bash
# Jenkins логи
kubectl logs -n jenkins deployment/jenkins --tail=100

# Argo CD логи
kubectl logs -n argocd deployment/argocd-server --tail=100

# Django app логи
kubectl logs -l app.kubernetes.io/name=django-app --tail=100
```

## 🎉 Очікуваний результат

Після успішного розгортання ви матимете:

1. **Jenkins Dashboard** з успішними збірками

   - Build History показує зелені builds
   - Pipeline візуалізація всіх етапів

2. **Argo CD Dashboard** з синхронізованим застосунком

   - Application Status: Healthy & Synced
   - Live манифести всіх ресурсів

3. **Django застосунок** працює в кластері
   - Pods: Running
   - HPA: активний
   - Service: доступний

## 🧹 Очищення ресурсів

```bash
# Видалити все що було створено
cd terraform
terraform destroy -auto-approve
```

## 📊 Схема CI/CD процесу

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   Developer     │     │    Jenkins      │     │    Argo CD      │
│                 │     │                 │     │                 │
│ git push ───────┼────▶│ 1. Build Image  │     │                 │
│                 │     │ 2. Push to ECR  │     │                 │
│                 │     │ 3. Update Helm  │     │ 4. Detect       │
│                 │     │    values.yaml  │────▶│    Changes      │
│                 │     │                 │     │ 5. Sync to K8s  │
└─────────────────┘     └─────────────────┘     └─────────────────┘
                                                          │
                                                          ▼
                                                 ┌─────────────────┐
                                                 │   EKS Cluster   │
                                                 │                 │
                                                 │ Django App Pods │
                                                 └─────────────────┘
```
