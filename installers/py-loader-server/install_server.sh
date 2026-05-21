#!/usr/bin/env bash
set -euo pipefail

REPO='IAMVaniir/python-loader'
PATH_IN_REPO='py-loader-server'
INSTALL_DIR="${1:-$(pwd)}"
PYTHON_CMD="$(command -v python3 || true)"
SYSTEMCTL_CMD="$(command -v systemctl || true)"

print_error(){ echo "ОШИБКА: $*" >&2; }
print_info(){ echo "ИНФОРМАЦИЯ: $*"; }

if [ -z "$PYTHON_CMD" ]; then
  print_error "Python 3 не найден. Установите Python 3 и запустите скрипт снова."
  exit 1
fi

if ! "$PYTHON_CMD" -m venv --help >/dev/null 2>&1; then
  print_error "Модуль venv недоступен. Установите пакет python3-venv или аналогичный."
  exit 1
fi

print_info "Каталог установки: $INSTALL_DIR"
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

print_info "Скачиваю файлы сервера (папка $PATH_IN_REPO) из репозитория GitHub..."
"$VENV_PYTHON" - <<'PY'
import sys, os, json, urllib.request

dest = os.getcwd()
repo = 'IAMVaniir/python-loader'
path = 'py-loader-server'

def fetch_dir(api_url, local_dir):
    req = urllib.request.Request(api_url, headers={'User-Agent': 'python-urllib/3'})
    with urllib.request.urlopen(req) as r:
        data = json.load(r)
    for item in data:
        t = item.get('type')
        if t == 'file':
            dl = item.get('download_url')
            if not dl:
                continue
            fname = os.path.join(local_dir, item.get('name'))
            print('Скачиваю', item.get('path'))
            urllib.request.urlretrieve(dl, fname)
        elif t == 'dir':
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

SERVICE_NAME="python-loader-server.service"
UNIT_PATH="/etc/systemd/system/$SERVICE_NAME"

if [ -z "$SYSTEMCTL_CMD" ]; then
  print_error "systemd (systemctl) не найден в системе. Невозможно создать systemd unit."
  echo
  echo "Если ваша система использует systemd, установите/включите его и запустите скрипт снова."
  exit 1
fi

# Определяем пользователя для запуска: если скрипт запущен через sudo, используем SUDO_USER, иначе текущий
RUN_USER="${SUDO_USER:-$(id -un)}"

MAIN_PY="$INSTALL_DIR/main.py"
if [ ! -f "$MAIN_PY" ]; then
  print_error "Файл main.py не найден в $INSTALL_DIR. Невозможно создать unit."
  exit 1
fi

print_info "Готовлю systemd unit: $UNIT_PATH (service запускает $MAIN_PY от имени $RUN_USER через venv)"

# Записываем unit — нужны права root
if [ "$(id -u)" -ne 0 ]; then
  print_info "Требуются права root для записи в $UNIT_PATH и управления systemd. Попрошу sudo."
  sudo bash -c "cat > '$UNIT_PATH' <<EOF
[Unit]
Description=Python Loader Server
After=network.target

[Service]
Type=simple
User=$RUN_USER
WorkingDirectory=$INSTALL_DIR
ExecStart=$VENV_PYTHON $MAIN_PY
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF"
  sudo systemctl daemon-reload
  sudo systemctl enable --now "$SERVICE_NAME"
else
  cat > "$UNIT_PATH" <<EOF
[Unit]
Description=Python Loader Server
After=network.target

[Service]
Type=simple
User=$RUN_USER
WorkingDirectory=$INSTALL_DIR
ExecStart=$VENV_PYTHON $MAIN_PY
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable --now "$SERVICE_NAME"
fi

print_info "Unit создан и запущен. Статус сервиса:"
if [ "$(id -u)" -ne 0 ]; then
  sudo systemctl status "$SERVICE_NAME" --no-pager
else
  systemctl status "$SERVICE_NAME" --no-pager
fi

print_info "Установка сервера завершена."
