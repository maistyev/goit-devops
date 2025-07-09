set -e  # Зупинити виконання при помилці

# Кольори для виводу
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Функція для виводу повідомлень
print_message() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Перевірка чи скрипт запущений з правами sudo
check_sudo() {
    if [[ $EUID -ne 0 ]]; then
        print_error "Цей скрипт потребує права sudo. Запустіть: sudo $0"
        exit 1
    fi
}

update_package_list() {
    print_message "Оновлення списку пакетів..."
    apt update -qq
}

is_docker_installed() {
    if command -v docker &> /dev/null; then
        return 0
    else
        return 1
    fi
}

install_docker() {
    print_message "Встановлення Docker..."
    
    apt remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true
    
    apt install -y apt-transport-https ca-certificates curl gnupg lsb-release
    
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
    
    apt update -qq
    apt install -y docker-ce docker-ce-cli containerd.io
    
    if [[ -n "$SUDO_USER" ]]; then
        usermod -aG docker "$SUDO_USER"
        print_warning "Перезайдіть в систему або виконайте 'newgrp docker' для застосування змін групи"
    fi
    
    systemctl start docker
    systemctl enable docker
    
    print_success "Docker встановлено успішно!"
}

is_docker_compose_installed() {
    if command -v docker-compose &> /dev/null || docker compose version &> /dev/null; then
        return 0
    else
        return 1
    fi
}

install_docker_compose() {
    print_message "Встановлення Docker Compose..."
    
    curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
    
    print_success "Docker Compose встановлено успішно!"
}

get_python_version() {
    if command -v python3 &> /dev/null; then
        python3 -c "import sys; print('.'.join(map(str, sys.version_info[:2])))"
    else
        echo "0.0"
    fi
}

# Порівняння версій
version_ge() {
    # Повертає 0 якщо $1 >= $2
    printf '%s\n%s\n' "$2" "$1" | sort -V -C
}

is_python_installed() {
    local current_version=$(get_python_version)
    if [[ "$current_version" != "0.0" ]] && version_ge "$current_version" "3.9"; then
        return 0
    else
        return 1
    fi
}

install_python() {
    print_message "Встановлення Python 3.9+..."
    
    apt install -y software-properties-common
    add-apt-repository -y ppa:deadsnakes/ppa
    apt update -qq
    

    apt install -y python3.11 python3.11-venv python3.11-dev python3-pip
    

    if ! command -v python3 &> /dev/null; then
        ln -sf /usr/bin/python3.11 /usr/bin/python3
    fi
    
    print_success "Python встановлено успішно!"
}

is_django_installed() {
    if python3 -c "import django" &> /dev/null; then
        return 0
    else
        return 1
    fi
}

install_django() {
    print_message "Встановлення Django..."
    
    python3 -m pip install --upgrade pip
    
    python3 -m pip install Django
    
    print_success "Django встановлено успішно!"
}


show_versions() {
    print_message "Встановлені версії:"
    
    if is_docker_installed; then
        echo "Docker: $(docker --version)"
    fi
    
    if is_docker_compose_installed; then
        if command -v docker-compose &> /dev/null; then
            echo "Docker Compose: $(docker-compose --version)"
        else
            echo "Docker Compose: $(docker compose version --short)"
        fi
    fi
    
    if is_python_installed; then
        echo "Python: $(python3 --version)"
    fi
    
    if is_django_installed; then
        echo "Django: $(python3 -c "import django; print(django.get_version())")"
    fi
}

main() {
    print_message "Запуск автоматичного встановлення development tools..."
    
    # Перевірка sudo прав
    check_sudo
    
    # Оновлення списку пакетів
    update_package_list
    
    # Перевірка та встановлення Docker
    if is_docker_installed; then
        print_success "Docker вже встановлений: $(docker --version)"
    else
        install_docker
    fi
    
    # Перевірка та встановлення Docker Compose
    if is_docker_compose_installed; then
        print_success "Docker Compose вже встановлений"
    else
        install_docker_compose
    fi
    
    # Перевірка та встановлення Python
    if is_python_installed; then
        print_success "Python 3.9+ вже встановлений: $(python3 --version)"
    else
        install_python
    fi
    
    # Перевірка та встановлення Django
    if is_django_installed; then
        local django_version=$(python3 -c "import django; print(django.get_version())")
        print_success "Django вже встановлений: $django_version"
    else
        install_django
    fi
    
    print_success "Всі інструменти встановлено!"
    echo ""
    show_versions
    
    echo ""
    print_message "Для використання Docker без sudo, перезайдіть в систему або виконайте:"
    echo "newgrp docker"
}

main "$@"