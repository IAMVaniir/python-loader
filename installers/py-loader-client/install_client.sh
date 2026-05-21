#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/IAMVaniir/python-loader"
INSTALL_DIR="${1:-$(pwd)}"
PYTHON_CMD="$(command -v python3 || true)"
CRONTAB_CMD="$(command -v crontab || true)"

print_error() {
  echo "ОШИБКА: $*" >&2
}

print_info() {
  echo "ИНФОРМАЦИЯ: $*"
}

if [ -z "$PYTHON_CMD" ]; then
  print_error "Python 3 не установлен. Установите Python 3 и запустите скрипт снова."
  exit 1
fi

if ! "$PYTHON_CMD" -m venv --help >/dev/null 2>&1; then
  print_error "Модуль venv недоступен. Установите пакет python3-venv или аналогичный."
  exit 1
fi

print_info "Используется каталог установки: $INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
cd "$INSTALL_DIR"

VENV_DIR="$INSTALL_DIR/.venv"
VENV_PYTHON="$VENV_DIR/bin/python"

if [ ! -d "$VENV_DIR" ]; then
  print_info "Создаю виртуальное окружение в $VENV_DIR"
  "$PYTHON_CMD" -m venv "$VENV_DIR"
fi

if [ ! -x "$VENV_PYTHON" ]; then
  print_error "Не удалось найти python в виртуальном окружении: $VENV_PYTHON"
  exit 1
fi

print_info "Скачиваю файлы из репозитория (папка py-loader-client)..."

# Используем GitHub API для получения списка файлов и загрузки только из папки py-loader-client
"$VENV_PYTHON" - <<'PY'
import sys, os, json, urllib.request

dest = os.getcwd()
repo = 'IAMVaniir/python-loader'
path = 'py-loader-client'

def fetch_dir(api_url, local_dir):
    req = urllib.request.Request(api_url, headers={'User-Agent': 'python-urllib/3'})
    with urllib.request.urlopen(req) as r:
        data = json.load(r)
    for item in data:
        if item.get('type') == 'file':
            dl = item.get('download_url')
            if not dl:
                continue
            fname = os.path.join(local_dir, item.get('name'))
            print('Скачиваю', item.get('path'))
            urllib.request.urlretrieve(dl, fname)
        elif item.get('type') == 'dir':
            subdir = os.path.join(local_dir, item.get('name'))
            os.makedirs(subdir, exist_ok=True)
            fetch_dir(item.get('url'), subdir)

api = f'https://api.github.com/repos/{repo}/contents/{path}'
os.makedirs(dest, exist_ok=True)
fetch_dir(api, dest)
PY

if [ ! -f "requirements.txt" ]; then
  print_error "Файл requirements.txt не найден в $INSTALL_DIR. Невозможно установить зависимости."
  exit 1
fi

print_info "Устанавливаю зависимости Python в виртуальное окружение..."
"$VENV_PYTHON" -m pip install --upgrade pip
"$VENV_PYTHON" -m pip install -r requirements.txt

if [ -z "$CRONTAB_CMD" ]; then
  print_error "cron не найден в системе."
  echo
  echo "Установите cron одной из команд ниже и запустите скрипт снова:"
  echo "  Debian/Ubuntu: sudo apt update && sudo apt install cron"
  echo "  CentOS/RHEL: sudo yum install cronie"
  echo "  Fedora: sudo dnf install cronie"
  echo "  Arch: sudo pacman -S cronie"
  exit 0
fi

print_info "Добавляю задания в cron для запуска client.py каждые 30 секунд"

CRON_WORKDIR="$INSTALL_DIR"
CRON_PYTHON="$VENV_PYTHON"
CRON_CLIENT="$CRON_WORKDIR/client.py"
CRON_MARKER="# python-loader-client cron entry"

# Определяем, для какого пользователя правим crontab: если установка через sudo, правим crontab SUDO_USER, иначе текущего пользователя
CRON_USER="${SUDO_USER:-$(id -un)}"
TMP_CRON=$(mktemp /tmp/python_loader_cron.XXXXXX)

if [ "$(id -u)" -eq 0 ]; then
  crontab -u "$CRON_USER" -l 2>/dev/null | grep -v -F "$CRON_MARKER" > "$TMP_CRON" || true
else
  crontab -l 2>/dev/null | grep -v -F "$CRON_MARKER" > "$TMP_CRON" || true
fi

cat <<EOF >> "$TMP_CRON"
# Запуск python-loader client каждые 30 секунд
* * * * * cd "$CRON_WORKDIR" && sleep 0 && "$CRON_PYTHON" "$CRON_CLIENT"  # $CRON_MARKER
* * * * * cd "$CRON_WORKDIR" && sleep 30 && "$CRON_PYTHON" "$CRON_CLIENT"  # $CRON_MARKER
EOF

if [ "$(id -u)" -eq 0 ]; then
  crontab -u "$CRON_USER" "$TMP_CRON"
else
  crontab "$TMP_CRON"
fi
rm -f "$TMP_CRON"

print_info "Задание cron установлено."
print_info "Текущие записи crontab:"
if [ "$(id -u)" -eq 0 ]; then
  crontab -u "$CRON_USER" -l
else
  crontab -l
fi

print_info "Установка завершена. Клиент теперь будет запускаться каждые 30 секунд через cron."
