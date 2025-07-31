# Terraform RDS Module

Універсальний модуль для створення AWS RDS баз даних або Aurora кластерів.

## Опис

Цей модуль дозволяє створювати:

- Звичайну RDS базу даних (PostgreSQL або MySQL)
- Aurora кластер (PostgreSQL або MySQL)
- Автоматично створює всі необхідні ресурси: DB Subnet Group, Security Group, Parameter Group

## Можливості

- ✅ Підтримка RDS та Aurora через один прапорець `use_aurora`
- ✅ Автоматичне створення Security Group з налаштованими правилами
- ✅ Автоматичне створення DB Subnet Group
- ✅ Автоматичне створення Parameter Group з базовими параметрами
- ✅ Підтримка PostgreSQL та MySQL
- ✅ Генерація випадкового пароля (якщо не вказано)
- ✅ Підтримка шифрування
- ✅ Підтримка Performance Insights
- ✅ Підтримка Enhanced Monitoring
- ✅ Налаштування резервного копіювання

## Використання

### Приклад 1: Звичайна RDS база даних PostgreSQL

```hcl
module "rds_postgres" {
  source = "./modules/rds"

  # Основні параметри
  identifier     = "my-app-db"
  use_aurora     = false
  engine         = "postgres"
  engine_version = "16.1"
  instance_class = "db.t3.micro"

  # База даних
  database_name   = "myapp"
  master_username = "dbadmin"
  # master_password = "SecurePassword123!" # Якщо не вказано, буде згенеровано

  # Мережа
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  # Дозволити доступ з певних CIDR блоків або Security Groups
  allowed_cidr_blocks        = ["10.0.0.0/16"]
  allowed_security_group_ids = [aws_security_group.app.id]

  # Сховище
  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp3"
  storage_encrypted     = true

  # Високий доступність
  multi_az = true

  # Резервне копіювання
  backup_retention_period = 7
  backup_window          = "03:00-04:00"
  maintenance_window     = "sun:04:00-sun:05:00"

  # Моніторинг
  performance_insights_enabled = true
  monitoring_interval         = 60
  enabled_cloudwatch_logs_exports = ["postgresql"]

  # Параметри бази даних
  parameters = {
    max_connections = "200"
    shared_buffers  = "256MB"
    work_mem        = "4MB"
    log_statement   = "all"
  }

  # Теги
  tags = {
    Environment = "production"
    Application = "myapp"
  }
}
```

### Приклад 2: Aurora PostgreSQL кластер

```hcl
module "aurora_postgres" {
  source = "./modules/rds"

  # Основні параметри
  identifier     = "my-aurora-cluster"
  use_aurora     = true
  engine         = "aurora-postgresql"
  engine_version = "15.4"

  # Конфігурація Aurora
  aurora_cluster_instances = 3
  aurora_instance_class   = "db.r6g.large"

  # База даних
  database_name   = "myapp"
  master_username = "dbadmin"

  # Мережа
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = [
    aws_security_group.app.id,
    aws_security_group.bastion.id
  ]

  # Резервне копіювання
  backup_retention_period = 30
  backup_window          = "03:00-04:00"

  # Шифрування
  storage_encrypted = true
  kms_key_id       = aws_kms_key.rds.arn

  # Захист від видалення
  deletion_protection = true
  skip_final_snapshot = false

  # Параметри кластера
  parameters = {
    max_connections               = "1000"
    shared_preload_libraries     = "pg_stat_statements"
    log_statement                = "all"
    log_min_duration_statement   = "1000"  # Log queries longer than 1 second
  }

  tags = {
    Environment = "production"
    Application = "myapp"
  }
}
```

### Приклад 3: MySQL RDS з мінімальною конфігурацією

```hcl
module "mysql_db" {
  source = "./modules/rds"

  identifier = "my-mysql-db"
  engine     = "mysql"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_cidr_blocks = ["10.0.0.0/16"]
}
```

### Приклад 4: Aurora MySQL кластер для тестування

```hcl
module "aurora_mysql_test" {
  source = "./modules/rds"

  identifier               = "test-aurora-mysql"
  use_aurora              = true
  engine                  = "aurora-mysql"
  aurora_cluster_instances = 1  # Один інстанс для тестування
  aurora_instance_class   = "db.t3.medium"

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  allowed_security_group_ids = [aws_security_group.test.id]

  # Для тестового середовища
  backup_retention_period = 1
  skip_final_snapshot    = true
  deletion_protection    = false

  tags = {
    Environment = "test"
  }
}
```

## Змінні

### Основні змінні

| Змінна                     | Опис                                                             | Тип      | За замовчуванням | Обов'язкова |
| -------------------------- | ---------------------------------------------------------------- | -------- | ---------------- | ----------- |
| `identifier`               | Назва RDS інстансу або Aurora кластеру                           | `string` | -                | Так         |
| `use_aurora`               | Створити Aurora кластер (true) чи звичайну RDS (false)           | `bool`   | `false`          | Ні          |
| `engine`                   | Тип бази даних: postgres, mysql, aurora-postgresql, aurora-mysql | `string` | `postgres`       | Ні          |
| `engine_version`           | Версія бази даних                                                | `string` | `null`           | Ні          |
| `instance_class`           | Клас інстансу для RDS                                            | `string` | `db.t3.micro`    | Ні          |
| `aurora_instance_class`    | Клас інстансу для Aurora                                         | `string` | `db.r6g.large`   | Ні          |
| `aurora_cluster_instances` | Кількість інстансів в Aurora кластері                            | `number` | `2`              | Ні          |

### Мережеві змінні

| Змінна                       | Опис                                           | Тип            | За замовчуванням | Обов'язкова |
| ---------------------------- | ---------------------------------------------- | -------------- | ---------------- | ----------- |
| `vpc_id`                     | ID VPC де буде створена база даних             | `string`       | -                | Так         |
| `subnet_ids`                 | Список subnet IDs для DB subnet group          | `list(string)` | -                | Так         |
| `allowed_cidr_blocks`        | CIDR блоки яким дозволено підключатися         | `list(string)` | `[]`             | Ні          |
| `allowed_security_group_ids` | Security group IDs яким дозволено підключатися | `list(string)` | `[]`             | Ні          |

### Змінні бази даних

| Змінна            | Опис                         | Тип      | За замовчуванням                             | Обов'язкова |
| ----------------- | ---------------------------- | -------- | -------------------------------------------- | ----------- |
| `database_name`   | Назва бази даних             | `string` | `null`                                       | Ні          |
| `master_username` | Ім'я головного користувача   | `string` | `dbadmin`                                    | Ні          |
| `master_password` | Пароль головного користувача | `string` | `null` (генерується)                         | Ні          |
| `port`            | Порт бази даних              | `number` | `null` (5432 для PostgreSQL, 3306 для MySQL) | Ні          |

### Змінні параметрів

| Змінна                   | Опис                      | Тип           | За замовчуванням         | Обов'язкова |
| ------------------------ | ------------------------- | ------------- | ------------------------ | ----------- |
| `parameters`             | Параметри бази даних      | `map(string)` | Див. нижче               | Ні          |
| `parameter_group_family` | Сімейство parameter group | `string`      | Автоматично визначається | Ні          |

Параметри за замовчуванням:

```hcl
{
  max_connections = "100"
  log_statement   = "all"
  work_mem        = "4096"
}
```

## Виходи

### Загальні виходи

| Назва                  | Опис                                                        |
| ---------------------- | ----------------------------------------------------------- |
| `endpoint`             | Основний endpoint для підключення (працює для RDS і Aurora) |
| `port`                 | Порт бази даних                                             |
| `database_name`        | Назва бази даних                                            |
| `master_username`      | Ім'я головного користувача                                  |
| `master_password`      | Пароль головного користувача (sensitive)                    |
| `security_group_id`    | ID security group                                           |
| `db_subnet_group_name` | Назва DB subnet group                                       |

### Виходи для RDS (коли use_aurora = false)

| Назва                  | Опис                  |
| ---------------------- | --------------------- |
| `db_instance_id`       | ID RDS інстансу       |
| `db_instance_endpoint` | Endpoint RDS інстансу |
| `db_instance_address`  | Адреса RDS інстансу   |

### Виходи для Aurora (коли use_aurora = true)

| Назва                            | Опис                         |
| -------------------------------- | ---------------------------- |
| `aurora_cluster_id`              | ID Aurora кластеру           |
| `aurora_cluster_endpoint`        | Writer endpoint              |
| `aurora_cluster_reader_endpoint` | Reader endpoint              |
| `aurora_instance_endpoints`      | Map endpoints всіх інстансів |

## Як змінити параметри

### Зміна типу бази даних

Для зміни типу бази даних використовується змінна `engine`:

```hcl
# PostgreSQL RDS
engine = "postgres"

# MySQL RDS
engine = "mysql"

# Aurora PostgreSQL
use_aurora = true
engine = "aurora-postgresql"

# Aurora MySQL
use_aurora = true
engine = "aurora-mysql"
```

### Зміна класу інстансу

```hcl
# Для RDS
instance_class = "db.t3.small"  # або "db.m5.large", "db.r6g.xlarge", тощо

# Для Aurora
aurora_instance_class = "db.r6g.large"  # або "db.r6g.xlarge", "db.r6g.2xlarge", тощо
```

### Додавання власних параметрів

```hcl
parameters = {
  max_connections = "500"
  shared_buffers  = "1GB"
  work_mem        = "16MB"
  # Додайте будь-які параметри для вашої БД
}
```

## Приклад повної інтеграції

```hcl
# Створення RDS для додатку
module "app_database" {
  source = "./modules/rds"

  identifier = "${var.environment}-${var.app_name}-db"
  use_aurora = var.environment == "production" ? true : false

  engine         = "postgres"
  engine_version = "16.1"

  # Різні класи для різних середовищ
  instance_class        = var.environment == "production" ? "db.r6g.large" : "db.t3.micro"
  aurora_instance_class = "db.r6g.large"
  aurora_cluster_instances = var.environment == "production" ? 3 : 1

  database_name   = var.app_name
  master_username = "appuser"

  vpc_id     = data.aws_vpc.main.id
  subnet_ids = data.aws_subnets.private.ids

  allowed_security_group_ids = [aws_security_group.app.id]

  # Production налаштування
  multi_az            = var.environment == "production"
  deletion_protection = var.environment == "production"

  backup_retention_period = var.environment == "production" ? 30 : 1

  tags = local.common_tags
}

# Використання виходів
resource "aws_ssm_parameter" "db_endpoint" {
  name  = "/${var.app_name}/${var.environment}/db/endpoint"
  type  = "String"
  value = module.app_database.endpoint
}

resource "aws_ssm_parameter" "db_password" {
  name  = "/${var.app_name}/${var.environment}/db/password"
  type  = "SecureString"
  value = module.app_database.master_password
}
```
