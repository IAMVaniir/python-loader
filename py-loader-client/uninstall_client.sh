#!/usr/bin/env bash
set -euo pipefail

CRON_MARKER="# python-loader-client cron entry"
CRONTAB_CMD="$(command -v crontab || true)"

print_info() { echo "ИНФОРМАЦИЯ: $*"; }
print_error() { echo "ОШИБКА: $*" >&2; }

if [ -z "$CRONTAB_CMD" ]; then
  print_error "crontab не найдена в системе. Невозможно удалить задания cron."
  echo
  echo "Установите cron и запустите этот скрипт снова."
  exit 0
fi

print_info "Получаю текущие записи crontab..."
TMP_ORIG=$(mktemp /tmp/python_loader_cron.orig.XXXXXX)
TMP_NEW=$(mktemp /tmp/python_loader_cron.new.XXXXXX)

# Определяем для какого пользователя редактируем crontab
CRON_USER="${SUDO_USER:-$(id -un)}"

if [ "$(id -u)" -eq 0 ]; then
  crontab -u "$CRON_USER" -l 2> /dev/null > "$TMP_ORIG" || true
else
  crontab -l 2> /dev/null > "$TMP_ORIG" || true
fi

# Проверяем наличие либо маркера, либо строки-комментария, которую добавляет инсталлятор
if ! (grep -q -F "$CRON_MARKER" "$TMP_ORIG" 2>/dev/null || grep -q -F "# Запуск python-loader client каждые 30 секунд" "$TMP_ORIG" 2>/dev/null); then
  print_info "Записи с маркером или связанные комментарии не найдены. Ничего не нужно удалять."
  rm -f "$TMP_ORIG" "$TMP_NEW"
  exit 0
fi

# Удаляем строки с маркером и отдельный комментарий, если он есть
grep -v -F "$CRON_MARKER" "$TMP_ORIG" | grep -v -F "# Запуск python-loader client каждые 30 секунд" > "$TMP_NEW" || true

# Если после удаления файл пустой — удаляем весь crontab, иначе ставим обновлённый
if [ -s "$TMP_NEW" ]; then
  if [ "$(id -u)" -eq 0 ]; then
    crontab -u "$CRON_USER" "$TMP_NEW"
    print_info "Записи cron с маркером и комментариями удалены. Текущий crontab:"
    crontab -u "$CRON_USER" -l
  else
    crontab "$TMP_NEW"
    print_info "Записи cron с маркером и комментариями удалены. Текущий crontab:"
    crontab -l
  fi
else
  if [ "$(id -u)" -eq 0 ]; then
    crontab -u "$CRON_USER" -r 2> /dev/null || true
  else
    crontab -r 2> /dev/null || true
  fi
  print_info "Все записи crontab удалены (после удаления маркеров и комментариев не осталось записей)."
fi

rm -f "$TMP_ORIG" "$TMP_NEW"
print_info "Готово."
