## Опис проєкту

Цей проєкт створює AWS інфраструктуру за допомогою Terraform з наступними компонентами:

- **S3 Backend**: S3 bucket для збереження Terraform state файлів з DynamoDB для блокування
- **VPC**: Віртуальна мережа з публічними та приватними підмережами
- **ECR**: Elastic Container Registry для Docker образів

## Структура модулів

**s3-backend**
Створює S3 bucket для збереження Terraform state файлів та DynamoDB таблицю для блокування стейтів.

**vpc**
Створює повну мережеву інфраструктуру з VPC, підмережами, Internet Gateway, NAT Gateway та маршрутизацією.

**ecr**
Створює ECR репозиторій з автоматичним скануванням образів та політикою lifecycle.

## Команди для роботи

'''bash

# Ініціалізація Terraform

terraform init

# Перегляд плану

terraform plan

# Застосування змін

terraform apply

# Знищення інфраструктури

terraform destroy
'''
Важливі замітки

1. Переконайтеся, що у вас налаштовані AWS credentials
2. Спочатку необхідно виконати 'terraform apply' без backend.tf, щоб створити S3 та DynamoDB
3. Потім додати backend.tf та виконати 'terraform init' для міграції стейту
