#!/usr/bin/env bash
set -euo pipefail

SERVICE_NAME="python-loader-server.service"
UNIT_PATH="/etc/systemd/system/$SERVICE_NAME"
SYSTEMCTL_CMD="$(command -v systemctl || true)"

print_info(){ echo "ИНФОРМАЦИЯ: $*"; }
print_error(){ echo "ОШИБКА: $*" >&2; }

if [ -z "$SYSTEMCTL_CMD" ]; then
  print_error "systemctl (systemd) не найден в системе. Невозможно удалить unit."
  exit 1
fi

print_info "Проверяю наличие unit: $SERVICE_NAME"
if ! systemctl list-unit-files | grep -q -F "$SERVICE_NAME"; then
  print_info "Unit $SERVICE_NAME не найден в списке unit-файлов. Нечего удалять."
  exit 0
fi

# Остановим сервис, если он запущен
if systemctl is-active --quiet "$SERVICE_NAME"; then
  print_info "Сервис запущен — останавливаю $SERVICE_NAME"
  if [ "$(id -u)" -ne 0 ]; then
    sudo systemctl stop "$SERVICE_NAME"
  else
    systemctl stop "$SERVICE_NAME"
  fi
else
  print_info "Сервис не запущен."
fi

# Отключаем autostart
if systemctl is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
  print_info "Отключаю автозапуск для $SERVICE_NAME"
  if [ "$(id -u)" -ne 0 ]; then
    sudo systemctl disable "$SERVICE_NAME"
  else
    systemctl disable "$SERVICE_NAME"
  fi
else
  print_info "Автозапуск для $SERVICE_NAME не включён или уже отключён."
fi

# Удаляем unit-файл
if [ -f "$UNIT_PATH" ]; then
  print_info "Удаляю unit-файл $UNIT_PATH (требуются права root)"
  if [ "$(id -u)" -ne 0 ]; then
    sudo rm -f "$UNIT_PATH"
  else
    rm -f "$UNIT_PATH"
  fi
else
  print_info "Файл $UNIT_PATH не найден на диске."
fi

# Перезагружаем конфигурацию systemd
print_info "Перезагружаю конфигурацию systemd"
if [ "$(id -u)" -ne 0 ]; then
  sudo systemctl daemon-reload
  sudo systemctl reset-failed
else
  systemctl daemon-reload
  systemctl reset-failed
fi

print_info "Проверяю статус (ожидаемо — unit не будет найден):"
if [ "$(id -u)" -ne 0 ]; then
  sudo systemctl status "$SERVICE_NAME" --no-pager || true
else
  systemctl status "$SERVICE_NAME" --no-pager || true
fi

print_info "Удаление unit завершено."
