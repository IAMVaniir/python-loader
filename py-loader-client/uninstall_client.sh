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

crontab -l 2> /dev/null > "$TMP_ORIG" || true

if ! grep -q -F "$CRON_MARKER" "$TMP_ORIG" 2>/dev/null; then
  print_info "Записи с маркером не найдены. Ничего не нужно удалять."
  rm -f "$TMP_ORIG" "$TMP_NEW"
  exit 0
fi

# Удаляем строки с маркером
grep -v -F "$CRON_MARKER" "$TMP_ORIG" > "$TMP_NEW" || true

# Если после удаления файл пустой — удаляем весь crontab, иначе ставим обновлённый
if [ -s "$TMP_NEW" ]; then
  crontab "$TMP_NEW"
  print_info "Записи cron с маркером удалены. Текущий crontab:"
  crontab -l
else
  crontab -r 2> /dev/null || true
  print_info "Все записи crontab удалены (после удаления маркеров не осталось записей)."
fi

rm -f "$TMP_ORIG" "$TMP_NEW"
print_info "Готово."
